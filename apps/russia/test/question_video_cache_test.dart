import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:crypto/crypto.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/services/question_video_api.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

List<int> body(int i) => List.generate(8192, (j) => (i + j) % 256);
Map<String, dynamic> row(int i) => {
  'questionId': '$i',
  'contentRevision': 'v',
  'format': 'packed-v1',
  'sha256': sha256.convert(body(i)).toString(),
  'bytes': 8192,
  'startupBytes': 1024,
  'captions': <dynamic>[],
};
QuestionVideoHint clip(int i) =>
    QuestionVideoHint.parse(row(i), {'$i': 'v'}, premium: true)!;

Future<void> until(bool Function() check) async {
  for (int i = 0; i < 400; i++) {
    if (check()) return;
    await Future<void>.delayed(const Duration(milliseconds: 10));
  }
  fail('Cache did not settle');
}

// Only the test transport rewrites configured HTTPS origins to loopback.
class _FixtureClient extends Fake implements HttpClient {
  _FixtureClient(this.socket, this.port);
  final HttpClient socket;
  final int port;
  @override
  set connectionTimeout(Duration? value) => socket.connectionTimeout = value;
  @override
  Future<HttpClientRequest> openUrl(String method, Uri url) {
    expect(url.scheme, 'https');
    expect(url.host, 'api.pdd-drive.app');
    return socket.openUrl(
      method,
      url.replace(scheme: 'http', host: '127.0.0.1', port: port),
    );
  }

  @override
  void close({bool force = false}) => socket.close(force: force);
}

void main() {
  late Directory temp;
  late bool allowed;
  late List<QuestionVideoCache> caches;
  QuestionVideoCache open(
    VideoFetch fetch, {
    String owner = 'a',
    int limit = 200000000,
    Duration chunkTimeout = const Duration(seconds: 12),
  }) {
    final cache = QuestionVideoCache(
      directory: temp,
      authorized: () => allowed,
      owner: owner,
      fetch: fetch,
      limit: limit,
      chunkTimeout: chunkTimeout,
    );
    caches.add(cache);
    return cache;
  }

  List<File> files() => temp
      .listSync(recursive: true)
      .whereType<File>()
      .where((e) => e.path.endsWith('.mp4'))
      .toList();
  setUp(() async {
    temp = await Directory.systemTemp.createTemp('lesson-fixture-');
    allowed = true;
    caches = [];
  });
  tearDown(() async {
    for (final cache in caches) {
      cache.dispose();
    }
    await temp.delete(recursive: true);
  });
  test('Resumed tickets wrap, marathons stay bounded and do not wrap', () {
    String id(int i) => '$i';
    expect(lessonWindow(20, 13, id), [
      for (int i = 0; i < 20; i++) id((i + 13) % 20),
    ]);
    expect(lessonWindow(800, 15, id), [for (int i = 15; i < 35; i++) id(i)]);
    expect(lessonWindow(800, 798, id), ['798', '799']);
    expect(lessonWindow(0, 0, id), isEmpty);
    expect(lessonWindow(5, 2, (i) => i.isOdd ? '' : 'x'), ['x']);
  });
  test('All 800 variants are indexed, preview strips media', () {
    final data =
        jsonDecode(
              File(
                '${QuestionVideoHint.directory}/ab.index.json',
              ).readAsStringSync(),
            )
            as Map;
    expect(data.length, 800);
    final spec =
        (jsonDecode(File('tools/question_video/pilot.json').readAsStringSync())
                as List)
            .single;
    expect(data[spec['questionId']], spec['contentRevision']);
    expect(
      QuestionVideoHint.parse(row(0), {'0': 'changed'}, premium: true),
      isNull,
    );
    expect(
      QuestionVideoHint.parse(row(0), {'0': 'v'}, premium: false)!.digest,
      isNull,
    );
    expect(
      QuestionVideoHint.parse(
        {...row(0), 'sha256': '../x'},
        {'0': 'v'},
        premium: true,
      ),
      isNull,
    );
    expect(
      QuestionVideoHint.parse(
        {...row(0), 'startupBytes': 9000},
        {'0': 'v'},
        premium: true,
      ),
      isNull,
    );
  });
  test(
    '20 full clips, two concurrent at most, no re-fetch after navigation or reopening',
    () async {
      final requests = <String>[];
      int running = 0, peak = 0;
      Stream<List<int>> fetch(
        QuestionVideoHint clip,
        int offset,
        HttpClient _,
      ) async* {
        requests.add(clip.id);
        running++;
        if (running > peak) peak = running;
        final bytes = body(int.parse(clip.id));
        yield bytes.sublist(offset, 1024);
        await Future<void>.delayed(const Duration(milliseconds: 4));
        yield bytes.sublist(1024);
        running--;
      }

      final lessons = List.generate(20, (i) => clip((i + 13) % 20));
      final cache = open(fetch)..select(lessons);
      await until(() => files().length == 20);
      expect(requests.first, '13');
      expect(requests.toSet(), hasLength(20));
      expect(peak, 2);
      cache.select(lessons.reversed);
      expect((await cache.source(lessons.first)).scheme, 'file');
      cache.dispose();
      final second = open(fetch)..select(lessons);
      for (final item in lessons) {
        expect((await second.source(item)).scheme, 'file');
      }
      expect(requests, hasLength(20));
      expect(files().every((file) => file.lengthSync() == 8192), isTrue);
    },
  );
  test(
    'Decoder reads the first bytes before completion, seeks without another network download',
    () async {
      final bytes = body(1), next = Completer<void>();
      int downloads = 0;
      final cache = open((c, offset, client) async* {
        downloads++;
        yield bytes.sublist(0, 1024);
        await next.future;
        yield bytes.sublist(1024);
      });
      final one = clip(1);
      cache.select([one, one]);
      final uri = await cache.source(one);
      expect(uri.host, '127.0.0.1');
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      Future<HttpClientResponse> get(String range, {Uri? url}) async {
        final request = await client.getUrl(url ?? uri);
        request.headers.set('Range', range);
        return request.close();
      }

      final first = await get('bytes=7-31');
      expect(first.statusCode, 206);
      expect(first.headers.value('Content-Range'), 'bytes 7-31/8192');
      expect(await first.expand((x) => x).toList(), bytes.sublist(7, 32));
      expect(files(), isEmpty);
      expect((await get('bytes=8192-')).statusCode, 416);
      expect(
        (await get(
          'bytes=0-1',
          url: uri.replace(path: '/bad/${one.digest}.mp4'),
        )).statusCode,
        404,
      );
      final seek = get('bytes=-8');
      next.complete();
      expect(await (await seek).expand((x) => x).toList(), bytes.sublist(8184));
      await until(() => files().length == 1);
      expect(downloads, 1);
      allowed = false;
      expect((await get('bytes=0-1')).statusCode, 404);
      await expectLater(cache.source(one), throwsStateError);
    },
  );
  test(
    'A stalled fetch releases playback and a late HTTP error cannot spoil retry',
    () async {
      final release = Completer<void>();
      final finished = Completer<void>();
      final item = clip(4);
      var attempts = 0;
      final cache = open((c, offset, client) async* {
        if (++attempts == 1) {
          await release.future;
          finished.complete();
          throw const HttpException('Lesson unavailable');
        }
        yield body(4);
      }, chunkTimeout: const Duration(milliseconds: 50));
      cache.select([item]);
      try {
        await expectLater(
          cache.source(item).timeout(const Duration(seconds: 3)),
          throwsStateError,
        );
        expect(files(), isEmpty);
        await cache.source(item);
        await until(() => files().length == 1);
      } finally {
        release.complete();
      }
      await finished.future;
      await Future<void>.delayed(Duration.zero);
      expect(attempts, 2);
      expect(files().single.readAsBytesSync(), body(4));
    },
  );
  test(
    'New ticket cancels the pending decoder, failed checks never poison the next attempt',
    () async {
      int count = 0;
      final wait = Completer<void>();
      final cache = open((c, offset, client) async* {
        if (c.id == '1') {
          await wait.future;
          yield body(1);
        } else {
          yield body(++count == 1 ? 3 : 2);
        }
      });
      final first = clip(1), second = clip(2);
      cache.select([first]);
      final canceled = expectLater(cache.source(first), throwsStateError);
      cache.select([second]);
      wait.complete();
      await canceled;
      await expectLater(cache.source(second), throwsStateError);
      expect(files(), isEmpty);
      await cache.source(second);
      await until(() => files().length == 1);
      expect(count, 2);
      expect(files().single.readAsBytesSync(), body(2));
    },
  );
  test(
    'Cache is account scoped, expired or corrupted files are replaced, no free downloads',
    () async {
      int requests = 0;
      Stream<List<int>> fetch(
        QuestionVideoHint c,
        int offset,
        HttpClient client,
      ) async* {
        requests++;
        yield body(3);
      }

      final item = clip(3);
      Future<void> read(String owner, int expected) async {
        final cache = open(fetch, owner: owner)..select([item]);
        await cache.source(item);
        await until(
          () =>
              files().length == expected &&
              files().every((f) => f.readAsBytesSync().first == 3),
        );
        cache.dispose();
      }

      allowed = false;
      final locked = open(fetch)..select([item]);
      await expectLater(locked.source(item), throwsStateError);
      expect(requests, 0);
      allowed = true;
      await read('a', 1);
      files().single.writeAsBytesSync(body(0));
      await read('a', 1);
      files().single.setLastModifiedSync(
        DateTime.now().subtract(const Duration(days: 9)),
      );
      await read('a', 1);
      await read('b', 2);
      expect(requests, 4);
    },
  );

  test(
    'API preview, resume on the same VPS and stop on a denied stream',
    () async {
      final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      final networking = HttpClient();
      final indexClient = HttpClient();
      addTearDown(() async {
        networking.close(force: true);
        indexClient.close(force: true);
        await server.close(force: true);
      });
      final seen = <String>[];
      final ranges = <String?>[];
      final item = clip(5), data = body(5);
      server.listen((request) async {
        final response = request.response;
        seen.add(request.uri.path);
        if (request.method == 'POST') {
          final query = jsonDecode(await utf8.decoder.bind(request).join());
          expect(query, {
            'ids': ['5'],
            'category': 'ab',
            'preview': true,
          });
          expect(request.headers.value('authorization'), isNull);
          response.headers.contentType = ContentType.json;
          response.write(
            jsonEncode({
              'lessons': [row(5), row(6)],
            }),
          );
        } else {
          ranges.add(request.headers.value('range'));
          response.headers.contentType = ContentType('video', 'mp4');
          if (ranges.length == 1) {
            // Simulate an interrupted response of unknown total length.
            response.headers.chunkedTransferEncoding = true;
            response.add(data.sublist(0, 2048));
            await response.flush();
          } else if (ranges.length == 2) {
            response.statusCode = 206;
            response.headers.set('Content-Range', 'bytes 2048-8191/8192');
            response.add(data.sublist(2048));
          } else {
            response.statusCode = 403;
          }
        }
        await response.close();
      });
      final api = HttpOverrides.runZoned(
        () => QuestionVideoApi('ab', () => allowed, () => allowed = false),
        createHttpClient: (_) => _FixtureClient(indexClient, server.port),
      );
      addTearDown(api.dispose);
      final preview = await api.lookup(
        ['5'],
        {'5': 'v', '6': 'v'},
        premium: false,
      );
      expect(preview.single.id, '5');
      expect(preview.single.digest, isNull);
      final client = _FixtureClient(networking, server.port);
      final bytes = await api.fetch(item, 0, client).expand((x) => x).toList();
      expect(bytes, data);
      expect(seen.first, '/api/question-videos/session');
      expect(seen.last, '/api/question-videos/ab/${item.digest}');
      expect(ranges, [null, 'bytes=2048-']);
      await expectLater(
        api.fetch(item, 0, client).drain<void>(),
        throwsA(isA<HttpException>()),
      );
      expect(allowed, isFalse);
      expect(ranges, hasLength(3));
    },
  );
}
