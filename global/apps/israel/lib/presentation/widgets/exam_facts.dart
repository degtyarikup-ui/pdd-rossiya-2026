import 'package:flutter/material.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/l10n/l10n.dart';

/// Show the simulator rules instead of ratings or pass-rate claims.
class ExamFacts extends StatelessWidget {
  const ExamFacts({super.key, this.onBlue = false, this.compact = false});

  final bool onBlue;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l = context.l10n;
    final rules = CountryConfig.current.examRules;
    final facts = [
      ('${rules.mainCount}', l.examQuestionUnit),
      ('${rules.totalMinutes}', l.examMinuteUnit),
      (l.onboardingMistakeLimit(rules.maxMistakes), l.onboardingMistakeUnit),
    ];
    final divider = onBlue
        ? colors.white.withValues(alpha: .32)
        : colors.divider;
    final foreground = onBlue ? colors.white : colors.primaryText;
    final secondary = onBlue ? colors.white : colors.secondaryText;
    return DecoratedBox(
      decoration: BoxDecoration(
        color: onBlue
            ? colors.white.withValues(alpha: .12)
            : colors.cardBackground,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: divider),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final narrow = constraints.maxWidth < 320 || compact;
          final stack =
              constraints.maxWidth <
              MediaQuery.textScalerOf(context).scale(238);
          final valueStyle = TextStyle(
            fontSize: narrow || stack ? 21 : 25,
            fontWeight: FontWeight.w800,
            color: foreground,
            height: 1.12,
            fontFeatures: const [FontFeature.tabularFigures()],
          );
          final unitStyle = TextStyle(
            fontSize: narrow ? 12 : 13,
            color: secondary,
            height: 1.2,
            fontWeight: FontWeight.w500,
          );
          return Padding(
            padding: EdgeInsets.symmetric(vertical: narrow ? 10 : 14),
            child: stack
                ? Column(
                    children: [
                      for (final (value, label) in facts)
                        Padding(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 16,
                            vertical: 4,
                          ),
                          child: MergeSemantics(
                            child: Wrap(
                              spacing: 10,
                              alignment: WrapAlignment.center,
                              crossAxisAlignment: WrapCrossAlignment.center,
                              children: [
                                Text(value, style: valueStyle),
                                Text(label, style: unitStyle),
                              ],
                            ),
                          ),
                        ),
                    ],
                  )
                : Row(
                    children: [
                      for (final (index, fact) in facts.indexed) ...[
                        if (index > 0)
                          Container(
                            color: divider,
                            width: 1,
                            height: narrow ? 28 : 36,
                          ),
                        Expanded(
                          child: MergeSemantics(
                            child: Column(
                              children: [
                                Text(fact.$1, style: valueStyle),
                                const SizedBox(height: 3),
                                Text(fact.$2, style: unitStyle),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
          );
        },
      ),
    );
  }
}
