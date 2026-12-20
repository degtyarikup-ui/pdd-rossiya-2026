import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/ai_tutor_button.dart';
import 'package:pdd_app/presentation/widgets/question_next_bottom_bar.dart';
import 'package:pdd_app/presentation/widgets/question_floating_actions.dart';

void main() {
  testWidgets(
    'Compact feed tutor has a readable PRO label and one hit target',
    (tester) async {
      var taps = 0;
      await tester.pumpWidget(
        MaterialApp(
          home: MediaQuery(
            data: const MediaQueryData(textScaler: TextScaler.linear(2)),
            child: Material(
              child: Center(
                child: AiTutorButton(
                  size: 44,
                  locked: true,
                  onPressed: () => taps++,
                ),
              ),
            ),
          ),
        ),
      );
      expect(find.text('PRO'), findsOneWidget);
      expect(tester.getSize(find.byType(AiTutorButton)), const Size.square(44));
      await tester.tap(find.byTooltip(appL10n.aiTutorPremiumRequired));
      await tester.pumpAndSettle();
      expect(taps, 1);
    },
  );

  testWidgets('Video appears above the tutor without moving it', (
    tester,
  ) async {
    const video = SizedBox.square(dimension: 52, key: ValueKey('video'));
    final tutor = find.byType(AiTutorButton);
    Future<void> show({Widget? videoButton}) async {
      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            floatingActionButtonLocation: QuestionFloatingActions.location,
            floatingActionButton: QuestionFloatingActions(
              videoButton: videoButton,
              onTutorPressed: () {},
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    await show();
    final anchor = tester.getRect(tutor);
    await show(videoButton: video);
    final play = tester.getRect(find.byWidget(video));
    expect(play.center.dx, anchor.center.dx);
    expect(play.bottom, lessThan(anchor.top));
    expect(tester.getRect(tutor), anchor);
    await show();
    expect(tester.getRect(tutor), anchor);
  });

  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets(
      'No touch tooltips on question actions in ${theme.brightness}',
      (tester) async {
        var opened = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              floatingActionButtonLocation: QuestionFloatingActions.location,
              floatingActionButton: QuestionFloatingActions(
                onTutorPressed: () => opened++,
              ),
              bottomNavigationBar: QuestionNextBottomBar(
                actionLabel: appL10n.nextQuestion,
                onAction: () {},
                isFavorite: false,
                onToggleFavorite: () {},
              ),
            ),
          ),
        );
        for (final label in [appL10n.aiSheetTitle, appL10n.addToFavorites]) {
          final target = find.byTooltip(label);
          expect(target, findsOneWidget);
          final press = await tester.startGesture(tester.getCenter(target));
          await tester.pump(const Duration(milliseconds: 750));
          await tester.pump(const Duration(milliseconds: 300));
          expect(find.text(label, findRichText: true), findsNothing);
          expect(Tooltip.dismissAllToolTips(), isFalse);
          await press.cancel();
          await tester.pumpAndSettle();
        }

        final tutor = find.byType(AiTutorButton);
        final button = tester.widget<IconButton>(
          find.descendant(of: tutor, matching: find.byType(IconButton)),
        );
        expect(
          button.style!.backgroundColor!.resolve({}),
          AppColors.premiumLime,
        );
        expect(button.style!.shape!.resolve({}), isA<CircleBorder>());
        expect(tester.getSize(tutor), const Size.square(52));
        expect((button.icon as CustomPaint).size, const Size.square(26));
        expect(
          tester.getCenter(tutor).dx,
          tester.getCenter(find.byType(QuestionFavoriteButton)).dx,
        );
        final bar = tester.getRect(find.byType(QuestionNextBottomBar));
        expect(bar.top - tester.getRect(tutor).bottom, closeTo(12, .001));
        expect(opened, 0);
        await tester.tap(tutor);
        await tester.pumpAndSettle();
        expect(opened, 1);
      },
    );
  }
}
