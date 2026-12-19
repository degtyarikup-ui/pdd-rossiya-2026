import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/data/services/notification_inbox_service.dart';
import 'package:pdd_israel/data/services/remote_notifications_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/notifications/notifications_screen.dart';
import 'package:pdd_israel/presentation/widgets/inbox_home_alert.dart';
import 'package:pdd_israel/presentation/widgets/notifications_bell_button.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mutable account/Premium state the inbox observes.
class _State {
  bool premium = false;
  DateTime? until;
  String? user = 'google_1';
  DateTime now = DateTime(2026, 10, 28, 12);
}

NotificationInboxService _inbox(_State s, {bool receivesPush = false}) =>
    NotificationInboxService.forTesting(
      premium: () => s.premium,
      premiumUntil: () => s.until,
      userId: () => s.user,
      receivesPush: () => receivesPush,
      now: () => s.now,
    );

AppNotice _news(
  String id, {
  String kind = 'news',
  int day = 20,
  bool push = false,
}) => AppNotice(
  id: id,
  title: 'Новые вопросы',
  body: 'Добавили разборы',
  kind: kind,
  push: push,
  createdAt: DateTime(2026, 10, day),
  expiresAt: DateTime(2026, 12, 1),
);

const _id1 = 'c069e042-5b7b-40a0-b15e-b80c4444ce1d';
const _id2 = 'd169e042-5b7b-40a0-b15e-b80c4444ce1d';

void main() {
  setUpAll(initAppDateFormatting);
  setUp(() => SharedPreferences.setMockInitialValues({}));
  test(
    'expired news leave the list and badges; permanent news remain read',
    () async {
      final s = _State();
      final inbox = _inbox(s);
      await inbox.init();
      final news = [
        AppNotice(
          id: _id1,
          title: 'Временное',
          body: '',
          kind: 'news',
          expiresAt: s.now.add(const Duration(seconds: 1)),
        ),
        AppNotice(
          id: _id2,
          title: 'Постоянное',
          body: '',
          kind: 'news',
          persistent: true,
          expiresAt: s.now,
        ),
      ];
      inbox.setNews(news, const {});
      expect(inbox.items, hasLength(2));
      await inbox.markNoticeRead(_id2);
      expect(inbox.unreadCount, 1);
      s.now = s.now.add(const Duration(seconds: 1));
      await inbox.refresh();
      expect(inbox.items.single.notice!.id, _id2);
      expect(inbox.unreadCount, 0);
      expect(inbox.homeAlertCount, 0);
    },
  );

  test('Premium start, extension and end are reported once each', () async {
    final s = _State()
      ..premium = true
      ..until = DateTime(2026, 11, 4);
    final inbox = _inbox(s);
    await inbox.init();
    await inbox.refresh();
    expect(inbox.items.map((i) => i.type), [InboxItemType.premiumStarted]);
    expect(inbox.items.single.premiumUntil, DateTime(2026, 11, 4));

    // Same date again: nothing new.
    await inbox.refresh();
    expect(inbox.items, hasLength(1));

    // Renewal adds a second "started" entry with the new date.
    s.until = DateTime(2027, 2, 2);
    await inbox.refresh();
    expect(inbox.items, hasLength(2));

    // Expiry, observed after the server no longer reports the date.
    s
      ..premium = false
      ..until = null
      ..now = DateTime(2027, 2, 3);
    await inbox.refresh();
    expect(inbox.items.first.type, InboxItemType.premiumEnded);
    expect(inbox.items.first.premiumUntil, DateTime(2027, 2, 2));
    await inbox.refresh();
    expect(
      inbox.items.where((i) => i.type == InboxItemType.premiumEnded),
      hasLength(1),
    );
  });

  test(
    'signing out is not the end of Premium; history is per account',
    () async {
      final s = _State()
        ..premium = true
        ..until = DateTime(2026, 11, 4);
      final inbox = _inbox(s);
      await inbox.init();
      await inbox.refresh();

      s
        ..premium = false
        ..user = null;
      await inbox.refresh();
      expect(inbox.items, isEmpty, reason: 'guest sees no account history');

      s.user = 'telegram_2';
      await inbox.refresh();
      expect(inbox.items, isEmpty);

      // Back to the first account before expiry: no "ended", same start entry.
      s
        ..user = 'google_1'
        ..premium = true;
      await inbox.refresh();
      expect(inbox.items.map((i) => i.type), [InboxItemType.premiumStarted]);
    },
  );

  test(
    'unread state: shown windows count as read, markAllRead persists',
    () async {
      final s = _State();
      final inbox = _inbox(s);
      await inbox.init();
      inbox.setNews([_news(_id1, day: 21), _news(_id2, kind: 'popup')], {_id2});
      expect(inbox.items.first.notice!.id, _id1, reason: 'newest first');
      expect(inbox.unreadCount, 1);

      await inbox.markAllRead();
      expect(inbox.hasUnread, isFalse);

      final again = _inbox(s);
      await again.init();
      again.setNews([_news(_id1, day: 21)], const {});
      expect(again.hasUnread, isFalse, reason: 'read marks survive restart');
    },
  );

  testWidgets('bell shows a badge until the inbox is opened', (tester) async {
    final s = _State();
    final inbox = _inbox(s);
    await tester.runAsync(inbox.init);
    inbox.setNews([_news(_id1)], const {});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: Center(child: NotificationsBellButton(service: inbox)),
        ),
      ),
    );
    expect(find.byKey(const ValueKey('inbox-unread-badge')), findsOneWidget);

    await tester.tap(find.byType(NotificationsBellButton));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);
    expect(find.text('Новые вопросы'), findsOneWidget);
    expect(find.byKey(const ValueKey('inbox-fresh-dot')), findsOneWidget);
    expect(inbox.hasUnread, isFalse);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byKey(const ValueKey('inbox-unread-badge')), findsNothing);
  });

  test('news are never shown as a popup window', () {
    final news = AppNotice.parse({
      'id': _id1,
      'kind': 'news',
      'title': 'Оплата по СБП',
      'body': 'Теперь доступна',
      'expiresAt': DateTime(2026, 12, 1).millisecondsSinceEpoch,
      'createdAt': DateTime(2026, 10, 1).millisecondsSinceEpoch,
      'action': 'premium',
    })!;
    expect(news.isNews, isTrue);
    expect(news.action, NoticeAction.premium);
    expect(news.createdAt, DateTime(2026, 10, 1));
    expect(appL10n.inboxTitle, isNotEmpty);
  });

  test('home reminder: closing hides it until another entry arrives', () async {
    final inbox = _inbox(_State());
    await inbox.init();
    inbox.setNews([_news(_id1)], const {});
    expect(inbox.homeAlertCount, 1);

    await inbox.dismissHomeAlert();
    expect(inbox.homeAlertCount, 0);
    expect(inbox.hasUnread, isTrue, reason: 'the bell keeps its badge');

    inbox.setNews([_news(_id1), _news(_id2, day: 22)], const {});
    expect(inbox.homeAlertCount, 1, reason: 'a new entry brings it back');

    await inbox.markAllRead();
    expect(inbox.homeAlertCount, 0);
  });

  test(
    'profile banner stays in inbox without a duplicate home alert',
    () async {
      final inbox = _inbox(_State());
      await inbox.init();
      inbox.setNews([_news(_id1, kind: 'profile')], const {});
      expect(inbox.items.single.notice!.isProfileBanner, isTrue);
      expect(inbox.unreadCount, 1);
      expect(inbox.homeAlertCount, 0);

      await inbox.markNoticeRead(_id1);
      expect(inbox.unreadCount, 0);
      expect(inbox.items, hasLength(1));
      final again = _inbox(_State());
      await again.init();
      again.setNews([_news(_id1, kind: 'profile')], const {});
      expect(again.hasUnread, isFalse);
    },
  );

  testWidgets('button-only profile has its label in the wide inbox preview', (
    tester,
  ) async {
    tester.view.physicalSize = const Size(1200, 900);
    tester.view.devicePixelRatio = 1;
    addTearDown(tester.view.resetPhysicalSize);
    addTearDown(tester.view.resetDevicePixelRatio);
    final inbox = _inbox(_State());
    await tester.runAsync(inbox.init);
    inbox.setNews([
      AppNotice(
        id: _id1,
        title: '',
        body: '',
        kind: 'profile',
        expiresAt: DateTime(2026, 12, 1),
        button: true,
        buttonText: 'Открыть билеты',
        action: NoticeAction.tickets,
      ),
    ], const {});
    await tester.pumpWidget(
      MaterialApp(home: NotificationsScreen(service: inbox)),
    );
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    final preview = find.byKey(ValueKey('inbox-preview-news_$_id1'));
    expect(preview, findsOneWidget);
    expect(
      find.descendant(of: preview, matching: find.text('Открыть билеты')),
      findsOneWidget,
    );
    expect(find.text(appL10n.inboxPictureTitle), findsNothing);
    expect(inbox.items.single.notice!.tap!.action, NoticeAction.tickets);
    expect(inbox.hasUnread, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('home reminder opens the inbox and disappears once read', (
    tester,
  ) async {
    final inbox = _inbox(_State());
    await tester.runAsync(inbox.init);
    inbox.setNews([_news(_id1), _news(_id2, day: 22)], const {});

    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: ListenableBuilder(
            listenable: inbox,
            builder: (_, _) => inbox.homeAlertCount > 0
                ? InboxHomeAlert(service: inbox)
                : const SizedBox.shrink(),
          ),
        ),
      ),
    );
    expect(find.text(appL10n.inboxHomeAlert(2)), findsOneWidget);

    await tester.tap(find.byType(InboxHomeAlert));
    await tester.runAsync(() => Future<void>.delayed(Duration.zero));
    await tester.pumpAndSettle();
    expect(find.byType(NotificationsScreen), findsOneWidget);

    await tester.tap(find.byIcon(Icons.arrow_back_rounded));
    await tester.pumpAndSettle();
    expect(find.byType(InboxHomeAlert), findsNothing);
  });

  test(
    'one signal per message: a received push or a home window keeps only the dot',
    () async {
      final pushed = _inbox(_State(), receivesPush: true);
      await pushed.init();
      pushed.setNews([
        _news(_id1, push: true),
        _news(_id2, kind: 'banner', day: 22),
      ], const {});
      expect(pushed.unreadCount, 2);
      expect(pushed.homeAlertCount, 0);

      // Seen on the home screen: the dot goes away too.
      await pushed.markNoticeRead(_id2);
      expect(pushed.unreadCount, 1);

      // Opening the push marks the campaign seen, which reads the entry.
      pushed.setNews([_news(_id1, push: true)], const {_id1});
      expect(pushed.hasUnread, isFalse);

      // Where the push could not arrive, the home screen reminds instead.
      SharedPreferences.setMockInitialValues({});
      final silent = _inbox(_State());
      await silent.init();
      silent.setNews([_news(_id1, push: true)], const {});
      expect(silent.homeAlertCount, 1);
    },
  );
}
