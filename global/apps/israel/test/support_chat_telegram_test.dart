import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/data/models/support_chat_message.dart';
import 'package:pdd_israel/data/services/support_chat_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/support/support_chat_screen.dart';

class _Chat extends Fake implements SupportChatService {
  final sends = <String>[];

  @override
  Future<List<SupportChatMessage>> loadCachedMessages() async => [];

  @override
  Future<List<SupportChatMessage>?> tryFetchMessages({int? since}) async => [];

  @override
  Future<void> saveCachedMessages(List<SupportChatMessage> messages) async {}

  @override
  Future<SupportChatMessage?> sendMessage(
    String text, {
    required bool telegramNoticeAccepted,
    List<int>? imageBytes,
    String? imageMimeType,
    String? localImagePath,
  }) async {
    expect(telegramNoticeAccepted, isTrue);
    sends.add(text);
    return null;
  }
}

void main() {
  for (final language in ['ru', 'en', 'he']) {
    testWidgets('one send action with Telegram notice and email in $language', (
      tester,
    ) async {
      final locale = Locale(language);
      updateAppLocale(locale);
      addTearDown(() => updateAppLocale(const Locale('ru')));
      tester.view.physicalSize = const Size(360, 640);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);
      final service = _Chat();
      Uri? opened;
      await tester.pumpWidget(
        MaterialApp(
          locale: locale,
          supportedLocales: AppLocalizations.supportedLocales,
          localizationsDelegates: AppLocalizations.localizationsDelegates,
          home: SupportChatScreen(
            service: service,
            onLaunchUrl: (uri) async {
              opened = uri;
              return true;
            },
          ),
        ),
      );
      await tester.pumpAndSettle();
      final notice = find.text(appL10n.supportChatTelegramNotice);
      expect(notice, findsOneWidget);
      expect(appL10n.supportChatTelegramNotice, contains('Telegram'));
      await tester.tap(find.byKey(const ValueKey('support-email-button')));
      await tester.pump();
      expect(opened?.scheme, 'mailto');
      expect(service.sends, isEmpty);
      await tester.enterText(find.byType(TextField), 'שלום');
      await tester.pump();
      final send = find.byIcon(Icons.send_rounded);
      expect(
        tester.getBottomLeft(notice).dy,
        lessThan(tester.getTopLeft(send).dy),
      );
      expect(service.sends, isEmpty);
      await tester.tap(send);
      await tester.pumpAndSettle();
      expect(service.sends, ['שלום']);
      await tester.tap(find.text(appL10n.supportChatRetry));
      await tester.pumpAndSettle();
      expect(service.sends, ['שלום', 'שלום']);
      await tester.pumpWidget(const SizedBox.shrink());
    });
  }
}
