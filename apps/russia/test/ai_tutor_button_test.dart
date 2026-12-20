import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/theme/app_theme.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/ai_tutor_button.dart';
import 'package:pdd_app/presentation/widgets/question_next_bottom_bar.dart';

void main() {
  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    testWidgets(
      'No touch tooltips on question actions in ${theme.brightness}',
      (tester) async {
        var opened = 0;
        await tester.pumpWidget(
          MaterialApp(
            theme: theme,
            home: Scaffold(
              floatingActionButton: AiTutorButton(onPressed: () => opened++),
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
        expect(tester.getSize(tutor), const Size.square(48));
        expect(opened, 0);
        await tester.tap(tutor);
        await tester.pumpAndSettle();
        expect(opened, 1);
      },
    );
  }
}
