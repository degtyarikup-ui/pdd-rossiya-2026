import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_ui/pdd_ui.dart' show AppColors;
import 'package:pdd_ui/study_progress.dart';

import '../l10n/gen/serbia_strings.dart';
import 'controller.dart';

export 'package:pdd_ui/study_progress.dart' show ReadinessGauge;

/// The current PDD home progress card, driven by Serbia's local study data.
class SerbiaStudyProgress extends StatelessWidget {
  const SerbiaStudyProgress({super.key, required this.controller});

  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final strings = SerbiaStrings.of(context);
    final catalog = controller.catalog;
    final progress = controller.progress;
    final answers = progress.questions;
    final correct = catalog.questions
        .where((q) => answers[q.id]?.isCorrect ?? false)
        .length;
    final answered = catalog.questions
        .where((q) => answers.containsKey(q.id))
        .length;
    final wrong = answered - correct;
    final tickets = catalog.tickets
        .where((ticket) => controller.ticketStudyStats(ticket).passed)
        .length;
    final totalQuestions = catalog.questions.length;
    final totalTickets = catalog.tickets.length;

    final readiness = totalQuestions > 0
        ? (correct / totalQuestions * 100).round()
        : 0;
    final remaining = math.max(0, totalQuestions - correct);

    return PddStudyProgress(
      readiness: readiness,
      readinessLabel: remaining > 0
          ? strings.progressRemaining(remaining)
          : strings.allPracticed,
      metrics: [
        PddStudyMetric('$answered', strings.answered.toLowerCase()),
        PddStudyMetric(
          '$correct',
          strings.correct.toLowerCase(),
          color: colors.green,
        ),
        PddStudyMetric(
          '$wrong',
          strings.wrong.toLowerCase(),
          color: colors.red,
        ),
        PddStudyMetric('$tickets/$totalTickets', strings.tests.toLowerCase()),
      ],
    );
  }
}
