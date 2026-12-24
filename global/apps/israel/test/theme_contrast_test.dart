import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/theme/app_theme.dart';
import 'package:pdd_israel/presentation/widgets/app_notice_widgets.dart';
import 'package:pdd_israel/presentation/widgets/question_answer_card.dart';

void check(Color ink, Color surface, {double minimum = 4.5}) {
  final visible = Color.alphaBlend(ink, surface);
  final fg = visible.computeLuminance() + .05;
  final bg = surface.computeLuminance() + .05;
  expect(
    fg > bg ? fg / bg : bg / fg,
    greaterThanOrEqualTo(minimum),
    reason: '$ink on $surface',
  );
}

void main() {
  for (final theme in [AppTheme.lightTheme, AppTheme.darkTheme]) {
    final c = theme.extension<AppThemeColors>()!;
    final scheme = theme.colorScheme;
    group(theme.brightness.name, () {
      test('body, captions, links and state labels stay legible', () {
        for (final surface in [
          c.background,
          c.cardBackground,
          c.searchFieldFill,
          c.gray,
          c.homeScreenBackground,
          c.homeStatGraySurface,
          c.lightBlueGray,
          c.lightAccent,
          c.redLight,
          c.greenLight,
          c.goldLightSurface,
          c.premiumAmberSurface,
          Color.alphaBlend(c.accentSurface10, c.cardBackground),
        ]) {
          check(c.primaryText, surface);
          check(c.secondaryText, surface);
        }
        for (final (ink, tint) in [
          (c.accent, c.lightAccent),
          (c.green, c.greenLight),
          (c.red, c.redLight),
          (c.gold, c.goldLightSurface),
          (c.premiumAmber, c.premiumAmberSurface),
        ]) {
          for (final surface in [
            tint,
            c.background,
            c.cardBackground,
            c.gray,
          ]) {
            check(ink, surface);
          }
        }
        check(c.green, c.homeGreenSurface);
        check(c.red, c.homeRedSurface);
        for (final stroke in [c.accent, c.greenStroke, c.goldStroke, c.red]) {
          check(stroke, c.gray, minimum: 3);
        }
        check(theme.inputDecorationTheme.hintStyle!.color!, c.searchFieldFill);
      });

      test('control labels, state fills and Material color pairs', () {
        for (final fill in [c.accentFill, c.greenFill, c.redFill, c.goldFill]) {
          check(c.white, fill);
          check(
            c.white,
            Color.alphaBlend(c.white.withValues(alpha: .10), fill),
          );
        }
        for (final button in [
          theme.elevatedButtonTheme.style!,
          theme.filledButtonTheme.style!,
        ]) {
          for (final states in [
            <WidgetState>{},
            {WidgetState.disabled},
          ]) {
            check(
              button.foregroundColor!.resolve(states)!,
              button.backgroundColor!.resolve(states)!,
            );
          }
        }
        check(scheme.onPrimary, scheme.primary);
        check(scheme.onSecondary, scheme.secondary);
        check(scheme.onSurface, scheme.surface);
        check(scheme.onError, scheme.error);
        check(scheme.onPrimaryContainer, scheme.primaryContainer);
        check(scheme.onSecondaryContainer, scheme.secondaryContainer);
        check(scheme.onErrorContainer, scheme.errorContainer);
        check(scheme.onSurfaceVariant, scheme.surfaceContainerHighest);
        check(
          theme.snackBarTheme.contentTextStyle!.color!,
          theme.snackBarTheme.backgroundColor!,
        );
      });

      testWidgets(
        'answer text, numbers and result icons on their actual fills',
        (tester) async {
          for (final mark in AnswerMark.values) {
            await tester.pumpWidget(
              MaterialApp(
                theme: theme,
                home: Scaffold(
                  body: QuestionAnswerCard(
                    number: 2,
                    text: 'Answer',
                    mark: mark,
                    keyPrefix: 'sample',
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final panels = tester
                .widgetList<AnimatedContainer>(
                  find.descendant(
                    of: find.byType(QuestionAnswerCard),
                    matching: find.byType(AnimatedContainer),
                  ),
                )
                .map((widget) => (widget.decoration! as BoxDecoration).color!)
                .toList();
            expect(panels, hasLength(2));
            check(
              tester.widget<Text>(find.text('Answer')).style!.color!,
              panels.first,
            );
            final number = find.text('2');
            if (number.evaluate().isNotEmpty) {
              check(tester.widget<Text>(number).style!.color!, panels.last);
            } else {
              check(
                tester.widget<Icon>(find.byType(Icon)).color!,
                panels.last,
                minimum: 3,
              );
            }
          }
        },
      );
    });
  }

  test('Premium, badges and configurable announcement colors', () {
    check(AppColors.primaryText, AppColors.premiumLime);
    check(AppColors.white.withValues(alpha: .92), AppColors.accentFill);
    for (final fill in [AppColors.accentFill, AppColors.greenFill]) {
      check(
        AppColors.white,
        Color.alphaBlend(AppColors.white.withValues(alpha: .08), fill),
      );
    }
    for (final r in [0, 64, 117, 118, 128, 192, 255]) {
      for (final g in [0, 64, 117, 118, 128, 192, 255]) {
        for (final b in [0, 64, 117, 118, 128, 192, 255]) {
          final color = Color.fromARGB(255, r, g, b);
          check(textOnNoticeAccent(color), color);
        }
      }
    }
  });
}
