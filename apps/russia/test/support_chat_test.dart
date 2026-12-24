import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:pdd_app/core/config/backend_config.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/data/services/network_retry.dart';
import 'package:pdd_app/data/models/support_chat_message.dart';
import 'package:pdd_app/data/services/support_chat_service.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SupportChatMessage Model Tests', () {
    test('Сериализация и десериализация сообщения пользователя', () {
      final msg = SupportChatMessage(
        id: 'msg_123',
        text: 'Здравствуйте! Вопрос по билету 3.',
        sender: SupportMessageSender.user,
        timestamp: 1728600000000,
        authorName: 'Иван',
        status: SupportMessageStatus.sent,
      );

      final json = msg.toJson();
      expect(json['id'], 'msg_123');
      expect(json['text'], 'Здравствуйте! Вопрос по билету 3.');
      expect(json['sender'], 'user');
      expect(json['ts'], 1728600000000);
      expect(json['authorName'], 'Иван');
      expect(json['status'], 'sent');

      final fromJson = SupportChatMessage.fromJson(json);
      expect(fromJson.id, msg.id);
      expect(fromJson.text, msg.text);
      expect(fromJson.isUser, isTrue);
      expect(fromJson.isSupport, isFalse);
      expect(fromJson.timestamp, msg.timestamp);
      expect(fromJson.authorName, msg.authorName);
      expect(fromJson.status, SupportMessageStatus.sent);
    });

    test('Сериализация и десериализация ответа поддержки', () {
      final msg = SupportChatMessage(
        id: 'tg_999',
        text: 'Добрый день! Разобрались, исправили.',
        sender: SupportMessageSender.support,
        timestamp: 1728600050000,
        authorName: 'Поддержка',
        status: SupportMessageStatus.sent,
      );

      final json = msg.toJson();
      expect(json['sender'], 'support');

      final fromJson = SupportChatMessage.fromJson(json);
      expect(fromJson.isSupport, isTrue);
      expect(fromJson.isUser, isFalse);
      expect(fromJson.text, msg.text);
      expect(fromJson.authorName, 'Поддержка');
    });

    test('Сериализация и десериализация сообщения с изображением', () {
      final msg = SupportChatMessage(
        id: 'img_msg_1',
        text: 'Посмотрите скриншот',
        imageUrl: '/api/support/file?fileId=xyz123',
        localImagePath: '/tmp/test.jpg',
        sender: SupportMessageSender.user,
        timestamp: 1728600000000,
        authorName: 'Анна',
        status: SupportMessageStatus.sent,
      );

      expect(msg.hasImage, isTrue);
      expect(msg.fullImageUrl, contains('/api/support/file?fileId=xyz123'));

      final json = msg.toJson();
      expect(json['imageUrl'], '/api/support/file?fileId=xyz123');
      expect(json['localImagePath'], '/tmp/test.jpg');

      final fromJson = SupportChatMessage.fromJson(json);
      expect(fromJson.imageUrl, msg.imageUrl);
      expect(fromJson.localImagePath, msg.localImagePath);
      expect(fromJson.hasImage, isTrue);
      expect(fromJson.fullImageUrl, msg.fullImageUrl);
    });

    test('copyWith обновляет поля без мутации оригинала', () {
      final original = SupportChatMessage(
        id: 'temp_1',
        text: 'Тест',
        sender: SupportMessageSender.user,
        timestamp: 1000,
        status: SupportMessageStatus.sending,
      );

      final updated = original.copyWith(
        id: 'server_1',
        status: SupportMessageStatus.sent,
      );

      expect(updated.id, 'server_1');
      expect(updated.status, SupportMessageStatus.sent);
      expect(updated.text, 'Тест');
      expect(original.id, 'temp_1');
      expect(original.status, SupportMessageStatus.sending);
    });
  });

  group('SupportChatService Storage Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    test('Генерация и сохранение уникального clientId', () async {
      final service = SupportChatService.instance;
      final id1 = await service.getClientId();
      expect(id1, isNotEmpty);
      expect(id1.startsWith('guest_'), isTrue);

      final id2 = await service.getClientId();
      expect(id2, equals(id1));
    });

    test('Кэширование и чтение сообщений из SharedPreferences', () async {
      final service = SupportChatService.instance;
      final messages = [
        SupportChatMessage(
          id: '1',
          text: 'Сообщение 1',
          imageUrl: '/api/support/file?fileId=test1',
          sender: SupportMessageSender.user,
          timestamp: 1000,
        ),
        SupportChatMessage(
          id: '2',
          text: 'Ответ 1',
          imageUrl: '/api/support/file?fileId=test2',
          sender: SupportMessageSender.support,
          timestamp: 2000,
        ),
      ];

      await service.saveCachedMessages(messages);
      final loaded = await service.loadCachedMessages();

      expect(loaded.length, 2);
      expect(loaded[0].id, '1');
      expect(loaded[0].text, 'Сообщение 1');
      expect(loaded[0].imageUrl, '/api/support/file?fileId=test1');
      expect(loaded[1].id, '2');
      expect(loaded[1].text, 'Ответ 1');
      expect(loaded[1].imageUrl, '/api/support/file?fileId=test2');
      expect(loaded[1].isSupport, isTrue);
    });
  });

  group('SupportChatService delivery', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
      NotifierRoute.reset();
      PackageInfo.setMockInitialValues(
        appName: 'Test',
        packageName: 'ru.pdd.pdd_app',
        version: '2.2.12',
        buildNumber: '75',
        buildSignature: '',
      );
    });
    tearDown(NotifierRoute.reset);

    test(
      'relative support photos follow the route that loaded the chat',
      () async {
        final service = SupportChatService.instance;
        final clientId = await service.getClientId();
        final hosts = BackendConfig.notifierHosts;
        const path = '/api/support/file?fileId=a%2Bb%2Fc&clientId=stale';
        final message = SupportChatMessage.fromJson({'imageUrl': path});
        Uri resolve(SupportChatMessage msg) =>
            Uri.parse(service.authenticatedImageUrl(msg.fullImageUrl!)!);

        NotifierRoute.remember('https://unconfigured.invalid');
        expect(resolve(message).origin, Uri.parse(hosts.first).origin);
        final requested = <String>[];
        final replies = await http.runWithClient(
          () => service.fetchMessages(),
          () => MockClient((request) async {
            requested.add(request.url.origin);
            if (requested.length < hosts.length) return http.Response('', 502);
            return http.Response(
              jsonEncode({
                'ok': true,
                'messages': [message.toJson()],
              }),
              200,
            );
          }),
        );
        expect(requested, hosts.map((host) => Uri.parse(host).origin));
        final photo = resolve(replies.single);
        expect(photo.origin, requested.last);
        expect(photo.queryParameters, {
          'fileId': 'a+b/c',
          'clientId': clientId,
        });
        expect(replies.single.toJson()['imageUrl'], path);
        NotifierRoute.remember(hosts.first);
        expect(resolve(replies.single).origin, requested.first);
      },
    );

    test(
      'support credentials require an exact trusted HTTPS file URL',
      () async {
        final service = SupportChatService.instance;
        await service.getClientId();
        final host = Uri.parse(BackendConfig.notifierHosts.first);
        const path = '/api/support/file?fileId=abc';
        expect(service.authenticatedImageUrl('${host.origin}$path'), isNotNull);
        for (final raw in [
          'https://outside.invalid$path',
          'https://${host.host}.outside.invalid$path',
          'https://${host.host}@outside.invalid$path',
          'https://someone@${host.authority}$path',
          'http://${host.authority}$path',
          '${host.replace(port: host.port == 444 ? 445 : 444).origin}$path',
          '//outside.invalid$path',
          'https://$path',
          '${host.origin}/api/support/messages',
          '${host.origin}$path%FF',
        ]) {
          expect(service.authenticatedImageUrl(raw), isNull);
        }
      },
    );

    test(
      '503 diagnostics distinguish delivery and storage without sharing the response',
      () {
        String code(String error, [int status = 503]) =>
            SupportChatService.sendFailureCode(
              http.Response(jsonEncode({'error': error}), status),
            );
        expect(code('support delivery unavailable'), 'http_503:delivery');
        expect(code('support storage unavailable'), 'http_503:storage');
        expect(code('support delivery unavailable', 504), 'http_504');
        expect(code('support storage unavailable PRIVATE'), 'http_503');
        expect(
          SupportChatService.sendFailureCode(http.Response.bytes([255], 503)),
          'http_503',
        );
        expect(
          SupportChatService.sendFailureCode(http.Response('PRIVATE', 503)),
          'http_503',
        );
      },
    );

    test(
      'sending uses the fallback when the primary hostname cannot be reached',
      () async {
        final calls = <Uri>[];
        final primary = Uri.parse(BackendConfig.notifierHosts.first);
        final fallback = Uri.parse(BackendConfig.notifierHosts.last);
        final result = await http.runWithClient(
          () => SupportChatService.instance.sendMessage('Help'),
          () => MockClient((request) async {
            if (request.url.path != '/api/support/send') {
              return http.Response('{}', 200);
            }
            calls.add(request.url);
            if (request.url.host == primary.host) {
              throw const SocketException('Failed host lookup');
            }
            expect(jsonDecode(request.body)['text'], 'Help');
            return http.Response(
              '{"ok":true,"message":{"id":"server-1","sender":"user","text":"Help","ts":1}}',
              200,
            );
          }),
        );
        expect(calls.map((url) => url.host), [primary.host, fallback.host]);
        expect(result?.id, 'server-1');
      },
    );

    test(
      'an ambiguous timeout is not automatically sent a second time',
      () async {
        final calls = <Uri>[];
        final result = await http.runWithClient(
          () => SupportChatService.instance.sendMessage('Help'),
          () => MockClient((request) async {
            if (request.url.path == '/api/support/send') {
              calls.add(request.url);
              throw TimeoutException('Response lost after delivery');
            }
            return http.Response('{}', 200);
          }),
        );
        expect(result, isNull);
        expect(calls, hasLength(1));
      },
    );

    test(
      'sending uses the previously working host without replaying HTTP 504',
      () async {
        NotifierRoute.remember(BackendConfig.notifierHosts.last);
        final calls = <Uri>[];
        final result = await http.runWithClient(
          () => SupportChatService.instance.sendMessage('Help'),
          () => MockClient((request) async {
            if (request.url.path == '/api/support/send') {
              calls.add(request.url);
              return http.Response('{}', 504);
            }
            return http.Response('{}', 200);
          }),
        );
        expect(result, isNull);
        expect(
          calls.single.origin,
          Uri.parse(BackendConfig.notifierHosts.last).origin,
        );
      },
    );

    test(
      'a slow successful send is awaited past the former eight-second timeout',
      () async {
        var calls = 0;
        final result = await http.runWithClient(
          () => SupportChatService.instance.sendMessage('Help'),
          () => MockClient((request) async {
            if (request.url.path != '/api/support/send') {
              return http.Response('{}', 200);
            }
            calls++;
            await Future<void>.delayed(const Duration(seconds: 9));
            return http.Response(
              jsonEncode({
                'ok': true,
                'message': {
                  'id': 'server-1',
                  'sender': 'user',
                  'text': 'Help',
                  'ts': 1,
                },
              }),
              200,
            );
          }),
        );
        expect(result?.id, 'server-1');
        expect(calls, 1);
      },
    );
  });

  group('SupportChatScreen Widget Tests', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({});
      FlutterSecureStorage.setMockInitialValues({});
    });

    testWidgets('Отображение экрана поддержки и элементов управления', (
      tester,
    ) async {
      await tester.pumpWidget(const MaterialApp(home: SupportChatScreen()));
      await tester.pumpAndSettle();

      // Проверяем наличие поля ввода, иконки отправки и кнопки прикрепления фото
      expect(find.byType(TextField), findsOneWidget);
      expect(find.byIcon(Icons.send_rounded), findsOneWidget);
      expect(find.byIcon(Icons.add_photo_alternate_rounded), findsOneWidget);
      expect(find.byIcon(Icons.arrow_back_rounded), findsOneWidget);
      expect(find.byIcon(Icons.support_agent_rounded), findsWidgets);
      expect(
        find.byKey(const ValueKey('support-email-button')),
        findsOneWidget,
      );
      expect(
        find.byKey(const ValueKey('support-telegram-button')),
        findsOneWidget,
      );
      expect(find.byIcon(Icons.mail_outline_rounded), findsOneWidget);
      expect(find.byIcon(Icons.telegram), findsOneWidget);
    });

    testWidgets('Кнопки почты и Telegram в navbar открывают нужные ссылки', (
      tester,
    ) async {
      final launched = <Uri>[];
      await tester.pumpWidget(
        MaterialApp(
          home: SupportChatScreen(
            onLaunchUrl: (uri) async {
              launched.add(uri);
              return uri.scheme != 'tg';
            },
          ),
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('support-email-button')));
      await tester.pump();
      expect(launched, [Uri(scheme: 'mailto', path: 'degtyarik.up@gmail.com')]);

      launched.clear();
      await tester.tap(find.byKey(const ValueKey('support-telegram-button')));
      await tester.pump();
      expect(launched, [
        Uri.parse('tg://resolve?domain=sergei_degtyarik'),
        Uri.parse('https://t.me/sergei_degtyarik'),
      ]);
    });

    testWidgets('Если почтовый клиент недоступен, адрес копируется в буфер', (
      tester,
    ) async {
      String? copiedText;
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            copiedText = (call.arguments as Map)['text'] as String?;
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );

      await tester.pumpWidget(
        MaterialApp(home: SupportChatScreen(onLaunchUrl: (_) async => false)),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.byKey(const ValueKey('support-email-button')));
      await tester.pump();

      expect(copiedText, 'degtyarik.up@gmail.com');
      expect(find.textContaining('degtyarik.up@gmail.com'), findsOneWidget);

      await tester.pump(const Duration(seconds: 4));
    });

    testWidgets('отказ буфера обмена не выдаётся за успешное копирование', (
      tester,
    ) async {
      tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        (call) async {
          if (call.method == 'Clipboard.setData') {
            throw PlatformException(code: 'clipboard_unavailable');
          }
          return null;
        },
      );
      addTearDown(
        () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          SystemChannels.platform,
          null,
        ),
      );
      await tester.pumpWidget(
        MaterialApp(home: SupportChatScreen(onLaunchUrl: (_) async => false)),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.byKey(const ValueKey('support-email-button')));
      await tester.pump();
      expect(
        find.text(appL10n.supportChatEmailCopied('degtyarik.up@gmail.com')),
        findsNothing,
      );
      expect(find.textContaining('degtyarik.up@gmail.com'), findsOneWidget);
      await tester.pump(const Duration(seconds: 4));
    });

    for (final lang in ['ru', 'en', 'kk']) {
      testWidgets('поддержка: узкий экран и 200% текста ($lang)', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(320, 568);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);
        updateAppLocale(Locale(lang));
        addTearDown(() => updateAppLocale(const Locale('ru')));
        await tester.pumpWidget(
          MaterialApp(
            locale: Locale(lang),
            localizationsDelegates: AppLocalizations.localizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(
                context,
              ).copyWith(textScaler: TextScaler.linear(2)),
              child: child!,
            ),
            home: const SupportChatScreen(),
          ),
        );
        await tester.pumpAndSettle();
        expect(tester.takeException(), isNull);
        expect(
          find.byKey(const ValueKey('support-email-button')).hitTestable(),
          findsOneWidget,
        );
        expect(
          find.byKey(const ValueKey('support-telegram-button')).hitTestable(),
          findsOneWidget,
        );
      });
    }
  });
}
