import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:pdd_serbia/auth.dart';
import 'package:pdd_serbia/progress.dart';
import 'package:pdd_serbia/progress_sync.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Storage implements SerbiaSessionStorage {
  String? value;
  @override
  Future<String?> read() async => value;
  @override
  Future<void> write(String value) async => this.value = value;
  @override
  Future<void> clear() async => value = null;
}

void main() {
  final today = DateTime.utc(2026, 12, 3);
  final profile = {
    'id': 'test_account',
    'name': 'Mila',
    'email': 'mila@example.test',
  };
  Map<String, dynamic> account({bool includeToken = true, DateTime? expiry}) =>
      {
        'user': profile,
        if (includeToken) 'token': 'server-session',
        'expiresAt': (expiry ?? today.add(const Duration(days: 3)))
            .toIso8601String(),
      };
  http.Response ok(Map<String, dynamic> data) =>
      http.Response(jsonEncode(data), 200);
  late _Storage storage;
  setUp(() => storage = _Storage());

  SerbiaAuth create(
    FutureOr<http.Response> Function(http.Request) handler, {
    Future<String?> Function()? credential,
    Future<void> Function()? forget,
  }) {
    final auth = SerbiaAuth(
      client: MockClient((req) async => handler(req)),
      storage: storage,
      googleCredential: credential ?? () async => 'google-credential',
      forgetGoogleAccount: forget ?? () async {},
      now: () => today,
    );
    addTearDown(auth.dispose);
    return auth;
  }

  test(
    'Google login automatically restores another phone and logout flushes the last answer',
    () async {
      var revision = 0;
      Map<String, dynamic> remote = {'epoch': 0, 'fields': {}};
      Future<http.Response> server(http.Request req) async {
        switch (req.url.pathSegments.last) {
          case 'google':
            return ok(account());
          case 'logout':
            return ok({'ok': true});
          case 'progress':
            expect(req.headers['Authorization'], 'Bearer server-session');
            final input = jsonDecode(req.body);
            if (input['revision'] != revision) {
              return ok({'revision': revision, 'snapshot': remote});
            }
            if (input['snapshot'] != null) {
              revision++;
              remote = input['snapshot'];
            }
            return ok({'revision': revision});
          default:
            throw StateError('Unexpected endpoint');
        }
      }

      Future<
        ({SerbiaAuth auth, SerbiaProgressStore store, SerbiaProgressSync sync})
      >
      install(String id) async {
        SharedPreferences.setMockInitialValues({});
        final store = SerbiaProgressStore(
          await SharedPreferences.getInstance(),
          writerId: id,
        );
        final auth = create(server, forget: () async {});
        final sync = SerbiaProgressSync(store, auth, () async {});
        addTearDown(sync.dispose);
        return (auth: auth, store: store, sync: sync);
      }

      Future<void> loginAndSync(
        SerbiaAuth auth,
        SerbiaProgressSync sync,
      ) async {
        final done = Completer<void>();
        sync.addListener(() {
          if (!done.isCompleted && sync.status == ProgressSyncStatus.complete) {
            done.complete();
          }
        });
        expect(await auth.signIn(), SerbiaAuthResult.success);
        await done.future.timeout(const Duration(seconds: 5));
      }

      final first = await install('a');
      await first.store.toggleFavorite('rs-15');
      await loginAndSync(first.auth, first.sync);
      await first.store.recordAnswer(
        'rs-15',
        correct: false,
        selectedAnswers: [1],
      );
      expect(await first.auth.signOut(), SerbiaAuthResult.success);
      final second = await install('b');
      await loginAndSync(second.auth, second.sync);
      final progress = await second.store.load();
      expect(progress.favorites, {'rs-15'});
      expect(progress.mistakes, {'rs-15'});
    },
  );

  test(
    'saves only the verified account and restores with the app session token',
    () async {
      final auth = create((req) {
        expect(req.url.path, '/api/serbia/auth/google');
        expect(req.method, 'POST');
        expect(jsonDecode(req.body), {'credential': 'google-credential'});
        expect(req.followRedirects, isFalse);
        return ok(account());
      });
      expect(await auth.signIn(), SerbiaAuthResult.success);
      expect(auth.user?.email, 'mila@example.test');
      expect(storage.value, isNot(contains('google-credential')));
      final relaunched = create((req) {
        expect(req.url.path, '/api/serbia/auth/me');
        expect(req.headers['Authorization'], 'Bearer server-session');
        return ok(account(includeToken: false));
      });
      expect(await relaunched.restore(), SerbiaAuthResult.success);
      expect(relaunched.user?.id, 'test_account');
    },
  );

  test(
    'cancelling account selection does not register; duplicate taps share no credential request',
    () async {
      final selection = Completer<String?>();
      var pickerCalls = 0;
      final auth = create(
        (_) => throw StateError('unexpected network request'),
        credential: () {
          pickerCalls++;
          return selection.future;
        },
      );
      final first = auth.signIn();
      expect(auth.busy, isTrue);
      expect(await auth.signIn(), SerbiaAuthResult.cancelled);
      selection.complete(null);
      expect(await first, SerbiaAuthResult.cancelled);
      expect(pickerCalls, 1);
      expect(auth.busy, isFalse);
      expect(auth.user, isNull);
      expect(storage.value, isNull);
    },
  );

  test('rejected Google credentials cannot create a local account', () async {
    final auth = create((_) => http.Response('{}', 401));
    expect(await auth.signIn(), SerbiaAuthResult.failed);
    expect(auth.user, isNull);
    expect(storage.value, isNull);
  });

  test(
    'an offline valid profile survives; a revoked session is removed on refresh',
    () async {
      storage.value = jsonEncode(account());
      var online = false;
      final auth = create((_) {
        if (!online) throw http.ClientException('offline');
        return http.Response('{}', 401);
      });
      expect(await auth.restore(), SerbiaAuthResult.unavailable);
      expect(auth.user?.name, 'Mila');
      online = true;
      expect(await auth.restore(), SerbiaAuthResult.success);
      expect(auth.user, isNull);
      expect(storage.value, isNull);
    },
  );

  test(
    'expired and malformed saved sessions return to guest without network access',
    () async {
      final auth = create(
        (req) => throw StateError('unexpected network request'),
      );
      storage.value = jsonEncode(account(expiry: today));
      expect(await auth.restore(), SerbiaAuthResult.success);
      expect(storage.value, isNull);
      expect(auth.user, isNull);
      storage.value = '{';
      expect(await auth.restore(), SerbiaAuthResult.failed);
      expect(storage.value, isNull);
    },
  );

  test(
    'deletion requires server confirmation; retry uses the same session',
    () async {
      storage.value = jsonEncode(account());
      var online = false;
      var forgotten = false;
      final auth = create(
        (req) {
          expect(req.headers['Authorization'], 'Bearer server-session');
          if (req.method == 'GET') return ok(account(includeToken: false));
          expect(req.method, 'DELETE');
          expect(req.url.path, '/api/serbia/auth/account');
          return online ? ok({'ok': true}) : http.Response('{}', 503);
        },
        forget: () async {
          forgotten = true;
        },
      );
      await auth.restore();
      expect(await auth.deleteAccount(), SerbiaAuthResult.unavailable);
      expect(auth.user?.id, profile['id']);
      expect(forgotten, isFalse);
      online = true;
      expect(await auth.deleteAccount(), SerbiaAuthResult.success);
      expect(auth.user, isNull);
      expect(storage.value, isNull);
      expect(forgotten, isTrue);
    },
  );

  test(
    'offline logout removes the remembered account on this device',
    () async {
      storage.value = jsonEncode(account());
      var revoked = false;
      final auth = create((req) {
        if (req.method == 'GET') return ok(account(includeToken: false));
        expect(req.method, 'POST');
        expect(req.url.path, '/api/serbia/auth/logout');
        revoked = true;
        throw http.ClientException('offline');
      });
      await auth.restore();
      expect(await auth.signOut(), SerbiaAuthResult.success);
      expect(revoked, isTrue);
      expect(storage.value, isNull);
      expect(auth.user, isNull);
    },
  );
}
