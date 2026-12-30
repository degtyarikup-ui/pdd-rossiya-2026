import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:path_provider/path_provider.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';

typedef VideoFetch =
    Stream<List<int>> Function(
      QuestionVideoHint clip,
      int offset,
      HttpClient client,
    );

// Feed the hash incrementally to avoid a synchronous multi-megabyte pass
// on the UI isolate at the same time the next question is animated.
class _Checksum implements Sink<Digest> {
  late final input = sha256.startChunkedConversion(this);
  String? value;
  @override
  void add(Digest digest) {
    value = digest.toString();
  }

  @override
  void close() {}
}

/// A decoder can start before the tail arrives. Unfinished bytes stay in
/// memory; only a complete verified MP4 is promoted into the private cache.
class _Download {
  _Download(this.clip);
  final QuestionVideoHint clip;
  HttpClient? client;
  File? file;
  Uint8List? bytes;
  _Checksum checksum = _Checksum();
  int received = 0;
  bool get complete => file != null || received == clip.bytes;
  bool get primed => complete || received >= clip.startupBytes;
  bool failed = false;
  bool busy = false;
  Completer<void> signal = Completer<void>();
  void wake() {
    signal.complete();
    signal = Completer<void>();
  }

  void cancel() {
    failed = true;
    client?.close(force: true);
    wake();
  }
}

class QuestionVideoCache {
  QuestionVideoCache({
    required this.owner,
    required this.fetch,
    required this.authorized,
    this.directory,
    this.limit = 200000000,
    this.chunkTimeout = const Duration(seconds: 12),
  });
  final String owner;
  final VideoFetch fetch;
  final bool Function() authorized;
  final Directory? directory;
  final int limit;
  final Duration chunkTimeout;
  static const lifetime = Duration(days: 7);
  static const _folder = 'pdd-lesson-cache-v1';
  final _tasks = <String, _Download>{};
  bool _closed = false;
  int _running = 0;
  String? _playing;
  Directory? _disk;
  Future<Directory?>? _opening;
  Future<HttpServer>? _binding;
  HttpServer? _local;
  final _secret = base64Url.encode(
    List.generate(24, (_) => Random.secure().nextInt(256)),
  );
  static String _key(String owner) =>
      sha256.convert(utf8.encode(owner)).toString();

  static Future<void> clearAccount(String owner) async {
    try {
      final dir = Directory(
        '${(await getTemporaryDirectory()).path}/$_folder/${_key(owner)}',
      );
      if (await dir.exists()) await dir.delete(recursive: true);
    } on Object {
      /* A cache may have already been reclaimed. */
    }
  }

  Future<Directory?> _open() async {
    try {
      final base = directory ?? await getTemporaryDirectory();
      final dir = Directory('${base.path}/$_folder/${_key(owner)}');
      await dir.create(recursive: true);
      _disk = dir;
      await _trim();
      return dir;
    } on Object {
      return null; // Playback still works with a read-only or full disk.
    }
  }

  Future<void> _trim() async {
    final dir = _disk;
    if (dir == null) return;
    try {
      final files = <({File file, DateTime updated, int size, bool pinned})>[];
      final expires = DateTime.now().subtract(lifetime);
      await for (final entry in dir.list(followLinks: false)) {
        if (_closed) return;
        if (entry is! File || !entry.path.endsWith('.mp4')) continue;
        final stat = await entry.stat();
        final digest = entry.uri.pathSegments.last.split('.').first;
        files.add((
          file: entry,
          updated: stat.modified,
          size: stat.size,
          pinned: _tasks.containsKey(digest),
        ));
      }
      files.sort(
        (a, b) => a.pinned == b.pinned
            ? b.updated.compareTo(a.updated)
            : (a.pinned ? -1 : 1),
      );
      int used = 0;
      for (final f in files) {
        if (_closed) return;
        if (f.updated.isBefore(expires) ||
            (!f.pinned && used + f.size > limit)) {
          await f.file.delete();
        } else {
          used += f.size;
        }
      }
    } on FileSystemException {
      /* Cache eviction is opportunistic. */
    }
  }

  bool _valid(_Download task) =>
      !_closed &&
      !task.failed &&
      _tasks[task.clip.digest] == task &&
      authorized();

  /// The insertion order is the actual ticket order, starting at the visible
  /// question. Never restart a useful download when the user swipes.
  void select(Iterable<QuestionVideoHint> clips) {
    if (_closed || !authorized()) return;
    final next = <String, _Download>{};
    for (final clip in clips.take(20)) {
      final key = clip.digest;
      if (key != null) next[key] = _tasks[key] ?? _Download(clip);
    }
    for (final entry in _tasks.entries) {
      if (!next.containsKey(entry.key)) entry.value.cancel();
    }
    _tasks
      ..clear()
      ..addAll(next);
    if (!_tasks.containsKey(_playing)) _playing = null;
    if (_tasks.isNotEmpty) {
      final first = _tasks.values.first;
      if (!first.busy && !first.complete && _running >= 2) {
        // Release a secondary slot immediately. Resume with Range later.
        for (final task in _tasks.values.toList().reversed) {
          if (task.client != null) {
            task.client!.close(force: true);
            task.client = null;
            break;
          }
        }
      }
    }
    _pump();
  }

  void focus(QuestionVideoHint? clip) {
    _playing = clip?.digest;
    final active = _tasks[_playing];
    if (active != null && !active.complete && !active.failed) {
      for (final other in _tasks.values) {
        if (other != active && !other.complete) {
          other.client?.close(force: true);
          other.client = null;
        }
      }
    }
    _pump();
  }

  void _pump() {
    if (_closed || !authorized() || _tasks.isEmpty) return;
    final first = _tasks[_playing] ?? _tasks.values.first;
    for (final task in [first, ..._tasks.values.where((t) => t != first)]) {
      if (_running >= 2) break;
      if (task != first &&
          !first.failed &&
          (!first.primed || (_playing != null && !first.complete))) {
        break;
      }
      if (task.busy || task.complete || task.failed) continue;
      _running++;
      task.busy = true;
      unawaited(
        _run(task).whenComplete(() {
          task.busy = false;
          _running--;
          _pump();
          if (_running == 0 && !_closed) unawaited(_trim());
        }),
      );
    }
  }

  Future<void> _run(_Download t) async {
    final clip = t.clip;
    final key = clip.digest!;
    try {
      final dir = await (_opening ??= _open());
      if (!_valid(t)) return;
      final file = dir == null ? null : File('${dir.path}/$key.mp4');
      if (file != null && t.received == 0) {
        try {
          if (await file.exists() &&
              await file.length() == clip.bytes &&
              (await sha256.bind(file.openRead()).first).toString() == key &&
              _valid(t)) {
            t.file = file;
            t.wake();
            await file.setLastModified(DateTime.now());
            return;
          }
        } on FileSystemException {
          if (t.complete) return;
        }
      }
      if (!_valid(t)) return;
      if (t.received == 0) t.checksum = _Checksum();
      t.bytes ??= Uint8List(clip.bytes);
      final client = HttpClient()
        ..connectionTimeout = const Duration(seconds: 6);
      t.client = client;
      StreamIterator<List<int>>? chunks;
      try {
        chunks = StreamIterator(fetch(clip, t.received, client));
        while (await chunks.moveNext().timeout(chunkTimeout)) {
          if (!_valid(t) || t.client != client) return;
          final part = chunks.current;
          if (part.length > clip.bytes - t.received) {
            throw const FormatException('Invalid media length');
          }
          final before = t.primed;
          final to = t.received + part.length;
          t.bytes!.setRange(t.received, to, part);
          t.checksum.input.add(part);
          t.received = to;
          if (to == clip.bytes) t.checksum.input.close();
          if (to == clip.bytes && t.checksum.value != key) {
            t.received = 0;
            throw const FormatException('Invalid media digest');
          }
          t.wake();
          if (!before && t.primed) _pump();
        }
        if (!_valid(t) || t.client != client) return;
        if (!t.complete) throw const FormatException('Incomplete media');
      } on Object {
        if (t.client != client) return;
        rethrow;
      } finally {
        client.close(force: true);
        t.client = null;
        // A stalled async* fetch can throw into cancel() after the timeout.
        // Release the slot now and consume only that late cancellation error.
        chunks?.cancel().ignore();
      }
      if (file != null && _valid(t)) {
        final temp = File('${file.path}.$_secret.tmp');
        try {
          await temp.writeAsBytes(t.bytes!, flush: true);
          if (!_valid(t)) return;
          await temp.rename(file.path);
          t.file = file;
          t.bytes = null;
        } on FileSystemException {
          /* Keep this ticket in RAM. */
        } finally {
          try {
            if (await temp.exists()) await temp.delete();
          } on FileSystemException {
            /* evicted */
          }
        }
      }
    } on Object {
      t.failed = true;
      t.bytes = null;
      t.received = 0;
      t.wake();
    }
  }

  Future<Uri> source(QuestionVideoHint clip) async {
    final task = _tasks[clip.digest];
    if (task == null || _closed || !authorized()) {
      throw StateError('Lesson unavailable');
    }
    if (task.failed) {
      task.failed = false;
      task.received = 0;
      _pump();
    }
    while (_valid(task) && !task.primed) {
      await task.signal.future;
    }
    if (!_valid(task)) throw StateError('Lesson unavailable');
    final file = task.file;
    if (file != null) {
      final exists = await file.exists();
      if (!_valid(task)) throw StateError('Lesson changed');
      if (exists) return file.uri;
    }
    if (task.file != null) {
      task.file = null;
      task.received = 0;
      _pump();
    }
    final local = await (_binding ??= _bind());
    if (!_valid(task)) throw StateError('Lesson changed');
    return Uri(
      scheme: 'http',
      host: '127.0.0.1',
      port: local.port,
      path: '/$_secret/${clip.digest}.mp4',
    );
  }

  // The native player requires a seekable URL. This per-ticket loopback
  // endpoint never accepts an upstream URL or a filesystem path.
  Future<HttpServer> _bind() async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    if (_closed) {
      await server.close(force: true);
      throw StateError('Closed');
    }
    _local = server;
    server.listen(_serve, onError: (Object _) {});
    return server;
  }

  Future<void> _serve(HttpRequest request) async {
    final response = request.response;
    try {
      final parts = request.uri.pathSegments;
      final task =
          parts.length == 2 &&
              parts.first == _secret &&
              parts.last.length == 68 &&
              parts.last.endsWith('.mp4')
          ? _tasks[parts.last.substring(0, parts.last.length - 4)]
          : null;
      if (task == null ||
          !_valid(task) ||
          !['HEAD', 'GET'].contains(request.method)) {
        response.statusCode = 404;
        return;
      }
      final size = task.clip.bytes;
      final range = request.headers.value(HttpHeaders.rangeHeader);
      final match = range == null
          ? null
          : RegExp(r'^bytes=(\d*)-(\d*)$').firstMatch(range);
      final left = int.tryParse(match?[1] ?? '');
      final right = int.tryParse(match?[2] ?? '');
      final start = left ?? (right == null ? 0 : max(0, size - right));
      final end = left == null ? size : min(size, (right ?? (size - 1)) + 1);
      if (range != null &&
          (match == null || (left == null && right == null) || end <= start)) {
        response.statusCode = 416;
        response.headers.set('Content-Range', 'bytes */$size');
        return;
      }
      response.headers
        ..set('Accept-Ranges', 'bytes')
        ..set('Content-Type', 'video/mp4')
        ..set('Cache-Control', 'no-store');
      if (range != null) {
        response.statusCode = 206;
        response.headers.set('Content-Range', 'bytes $start-${end - 1}/$size');
      }
      response.contentLength = end - start;
      if (request.method == 'HEAD') return;
      int cursor = start;
      while (cursor < end && _valid(task)) {
        final file = task.file;
        if (file != null) {
          await response.addStream(file.openRead(cursor, end));
          return;
        }
        if (cursor >= task.received) {
          await task.signal.future.timeout(const Duration(seconds: 14));
          continue;
        }
        final next = min(end, task.received);
        response.add(Uint8List.sublistView(task.bytes!, cursor, next));
        cursor = next;
        await response.flush();
      }
    } on Object {
      /* Native players close and reopen ranges on seek. */
    } finally {
      try {
        await response.close();
      } on Object {
        /* client closed */
      }
    }
  }

  void dispose() {
    _closed = true;
    for (final t in _tasks.values) {
      t.cancel();
    }
    _tasks.clear();
    unawaited(_local?.close(force: true));
  }
}
