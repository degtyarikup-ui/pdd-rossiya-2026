import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_ui/study_progress.dart';

export 'package:pdd_ui/study_progress.dart' show ReadinessGauge;

/// Верх главного экрана: готовность к экзамену и четыре числа в одной
/// карточке. Серия дней живёт в профиле, рядом с достижениями.
///
/// Раньше это были две белые плиты одинакового веса, а внутри — четыре
/// цветные плитки. Ни один элемент не доминировал, и ответ на главный вопрос
/// («я готов сдавать?») был набран самым мелким кеглем на экране.
///
/// Здесь цвет тратится один раз — на дугу готовности. Зелёный и красный
/// остаются только на самих числах, без плашек, чтобы цвет снова означал
/// состояние, а не категорию.
class ProgressPanelCard extends StatelessWidget {
  const ProgressPanelCard({super.key, required this.stats});

  final Map<String, int> stats;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final correct = stats['correctAnswers'] ?? 0;
    final answered = stats['answeredQuestions'] ?? 0;
    final wrong = stats['wrongQuestions'] ?? 0;
    final tickets = stats['passedTickets'] ?? 0;
    final totalQuestions = stats['totalQuestions'] ?? 0;
    final totalTickets = stats['totalTickets'] ?? 0;

    final readiness = totalQuestions > 0
        ? (correct / totalQuestions * 100).round()
        : 0;
    final remaining = math.max(0, totalQuestions - correct);

    return PddStudyProgress(
      readiness: readiness,
      readinessLabel: remaining > 0
          ? appL10n.progressRemaining(remaining)
          : appL10n.progressAllDone,
      metrics: [
        PddStudyMetric('$answered', appL10n.progressDone),
        PddStudyMetric(
          '$correct',
          appL10n.progressCorrect,
          color: colors.green,
        ),
        PddStudyMetric('$wrong', appL10n.progressWrong, color: colors.red),
        PddStudyMetric('$tickets/$totalTickets', appL10n.progressTickets),
      ],
    );
  }
}
