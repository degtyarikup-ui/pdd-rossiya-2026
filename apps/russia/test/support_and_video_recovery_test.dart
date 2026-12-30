import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/data/models/support_chat_message.dart';
import 'package:pdd_app/data/models/ticket_category.dart';
import 'package:pdd_app/data/services/question_video_cache.dart';
import 'package:pdd_app/data/services/question_video_library.dart';
import 'package:pdd_app/data/services/support_chat_service.dart';
import 'package:pdd_app/data/services/support_inbox.dart';
import 'package:pdd_app/data/sources/question_video_hints.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/support/support_chat_screen.dart';
import 'package:pdd_app/presentation/widgets/question_video_ticket.dart';
import 'package:shared_preferences/shared_preferences.dart';

const _reply = SupportChatMessage(
  id: 'old_reply',
  text: 'Reply to A',
  sender: SupportMessageSender.support,
  timestamp: 2000,
);
const _mine = SupportChatMessage(
  id: 'new_msg',
  text: 'More details',
  sender: SupportMessageSender.user,
  timestamp: 3000,
);

class _Service extends Fake implements SupportChatService {
  final server = <SupportChatMessage>[];
  final cursors = <int?>[];
  List<SupportChatMessage> cache = [];
  final pending = Completer<SupportChatMessage>();
  @override
  Future<List<SupportChatMessage>> loadCachedMessages() async => List.of(cache);
  @override
  Future<void> saveCachedMessages(List<SupportChatMessage> messages) async {
    cache = List.of(messages);
  }

  @override
  Future<List<SupportChatMessage>?> tryFetchMessages({int? since}) async {
    cursors.add(since);
    return server.where((message) => message.timestamp > (since ?? 0)).toList();
  }

  @override
  Future<SupportChatMessage?> sendMessage(
    String text, {
    List<int>? imageBytes,
    String? imageMimeType,
    String? localImagePath,
  }) async {
    server.add(_mine);
    return await pending.future;
  }
}

class _Library implements QuestionVideoLibrary {
  int attempts = 0;
  @override
  QuestionVideoCache? get cache => null;
  @override
  void dispose() {}
  @override
  Future<List<QuestionVideoHint>> lookup(List<String> ids) async {
    if (++attempts == 1) throw TimeoutException('Offline');
    return [
      QuestionVideoHint.parse(
        {'questionId': 'a', 'contentRevision': 'r'},
        {'a': 'r'},
        premium: false,
      )!,
    ];
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  setUpAll(initAppDateFormatting);
  setUp(() {
    SharedPreferences.setMockInitialValues({});
    SupportInbox.instance.clientId = () async => 'A';
  });

  test('A late reply is discarded after the active profile changes', () async {
    final inbox = SupportInbox.instance;
    final ready = Completer<void>(),
        late = Completer<List<SupportChatMessage>>();
    final announcements = <String>[];
    var owner = 'A';
    inbox.clientId = () async => owner;
    inbox.onReply = (msg) => announcements.add('$owner received ${msg.text}');
    await inbox.markShown([
      const SupportChatMessage(
        id: 'hello',
        text: 'Hello',
        sender: SupportMessageSender.user,
        timestamp: 1000,
      ),
    ]);
    inbox.fetch = ({int? since}) async {
      ready.complete();
      return late.future;
    };
    final poll = inbox.poll();
    await ready.future;
    owner = 'B';
    await SupportChatService.clearAccountCache('A');
    late.complete([_reply]);
    await poll;
    expect(announcements, isEmpty);
    expect(
      (await SharedPreferences.getInstance()).containsKey(
        'support_inbox_seen_A',
      ),
      isFalse,
    );
  });

  for (final delayed in [false, true]) {
    testWidgets(
      delayed
          ? 'Poll before send response does not duplicate outgoing message'
          : 'Chat preserves operator reply just before user message',
      (tester) async {
        final service = _Service();
        Widget screen() =>
            MaterialApp(home: SupportChatScreen(service: service));
        await tester.pumpWidget(screen());
        await tester.pumpAndSettle();
        expect(service.cursors, [null]);
        if (!delayed) {
          service.server.add(_reply);
          service.pending.complete(_mine);
        }
        await tester.enterText(find.byType(TextField), _mine.text);
        await tester.pump();
        await tester.tap(find.byIcon(Icons.send_rounded));
        await tester.pump(const Duration(milliseconds: 250));
        expect(service.server.last, _mine);
        await tester.pump(const Duration(seconds: 4));
        await tester.pump(const Duration(milliseconds: 250));
        if (delayed) {
          service.pending.complete(_mine);
          await tester.pumpAndSettle();
          expect(service.cache.map((msg) => msg.id), [_mine.id]);
        } else {
          await tester.pumpWidget(const SizedBox());
          await tester.pumpWidget(screen());
          await tester.pumpAndSettle();
          expect(service.cursors, [null, null, null]);
          expect(service.cache.map((msg) => msg.id), [_reply.id, _mine.id]);
          expect(find.text(_reply.text), findsOneWidget);
        }
        await tester.pumpWidget(const SizedBox());
      },
    );
  }

  testWidgets(
    'Video discovery resumes after reconnect and resume on the same question',
    (tester) async {
      final library = _Library();
      QuestionVideoLibrary open({
        required String category,
        required bool premium,
        required String? owner,
        required bool Function() authorized,
        required void Function() denied,
      }) => library;
      Widget question() => QuestionVideoTicket(
        category: TicketCategory.ab,
        enabled: true,
        count: 1,
        index: 0,
        idAt: (_) => 'a',
        premium: false,
        builder: (context, video) =>
            Text(video == null ? 'missing' : 'present'),
      );
      final version = ValueNotifier(0);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [videoLibraryProvider.overrideWithValue(open)],
          child: MaterialApp(
            home: ValueListenableBuilder<int>(
              valueListenable: version,
              builder: (_, _, _) => question(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(library.attempts, 1);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump(const Duration(seconds: 10));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      version.value++;
      await tester.pump(const Duration(minutes: 2));
      await tester.pumpAndSettle();
      expect(library.attempts, 2);
      expect(find.text('present'), findsOneWidget);
      await tester.pumpWidget(const SizedBox());
      version.dispose();
    },
  );
}
