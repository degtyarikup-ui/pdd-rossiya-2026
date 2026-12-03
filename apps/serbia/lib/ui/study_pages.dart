import 'package:flutter/material.dart';
import 'package:pdd_ui/app_chrome_icon_button.dart';
import 'package:pdd_ui/app_dimensions.dart';

import '../l10n/gen/serbia_strings.dart';
import 'controller.dart';
import 'quiz.dart';
import 'theme.dart';

class SerbiaTopicsPage extends StatelessWidget {
  const SerbiaTopicsPage({super.key, required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return _StudyCatalogue(
      controller: controller,
      title: strings.topics,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final topics = controller.catalog.topics;
            final columns =
                constraints.maxWidth >= 720 &&
                    MediaQuery.textScalerOf(context).scale(14) <= 19
                ? 2
                : 1;
            return ListView.builder(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
              ),
              itemCount: (topics.length / columns).ceil(),
              itemBuilder: (context, row) {
                Widget card(int index) {
                  if (index >= topics.length) return const SizedBox.shrink();
                  final topic = topics[index];
                  final correct = topic.questions
                      .where(
                        (question) =>
                            controller
                                .progress
                                .questions[question.id]
                                ?.isCorrect ??
                            false,
                      )
                      .length;
                  final colors = context.colors;
                  final Color tone;
                  final Color surface;
                  if (correct == 0) {
                    tone = colors.secondaryText;
                    surface = tone.withValues(alpha: .12);
                  } else if (correct == topic.questions.length) {
                    tone = colors.green;
                    surface = colors.greenLight;
                  } else {
                    tone = colors.accent;
                    surface = colors.accentSurface10;
                  }
                  return Panel(
                    radius: AppDimensions.smallRadius,
                    onTap: () {
                      controller.feedback();
                      openStudy(
                        context,
                        controller,
                        title: topic.name,
                        questions: topic.questions,
                      );
                    },
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            topic.name,
                            style: TextStyle(
                              fontSize: 14,
                              fontWeight: FontWeight.w500,
                              color: colors.primaryText,
                            ),
                          ),
                        ),
                        const SizedBox(width: AppDimensions.spacingM),
                        _ProgressPill(
                          value: '$correct/${topic.questions.length}',
                          tone: tone,
                          surface: surface,
                          padding: const EdgeInsets.symmetric(
                            horizontal: 12,
                            vertical: 6,
                          ),
                        ),
                      ],
                    ),
                  );
                }

                final index = row * columns;
                return Padding(
                  padding: const EdgeInsets.only(
                    bottom: AppDimensions.spacingM,
                  ),
                  child: columns == 1
                      ? card(index)
                      : Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(child: card(index)),
                            const SizedBox(width: AppDimensions.spacingM),
                            Expanded(child: card(index + 1)),
                          ],
                        ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class SerbiaTestsPage extends StatelessWidget {
  const SerbiaTestsPage({super.key, required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return _StudyCatalogue(
      controller: controller,
      title: strings.tests,
      child: ListenableBuilder(
        listenable: controller,
        builder: (context, _) => LayoutBuilder(
          builder: (context, constraints) {
            final width = constraints.maxWidth;
            final textScale = MediaQuery.textScalerOf(context).scale(18) / 18;
            final columns = textScale > 1.3
                ? (width < 600 ? 1 : 2)
                : width >= 960
                ? 4
                : width >= 680
                ? 3
                : 2;
            final aspect = switch (columns) {
              1 || 2 => 2.05,
              3 => 1.88,
              _ => 1.72,
            };
            final gridPadding = width < 400
                ? AppDimensions.spacingS
                : AppDimensions.screenPadding;
            final tickets = controller.catalog.tickets;
            return GridView.builder(
              padding: EdgeInsets.all(gridPadding),
              gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
                crossAxisCount: columns,
                mainAxisSpacing: AppDimensions.spacingM,
                crossAxisSpacing: AppDimensions.spacingM,
                childAspectRatio: aspect,
              ),
              itemCount: tickets.length,
              itemBuilder: (context, index) {
                final ticket = tickets[index];
                final colors = context.colors;
                final stats = controller.ticketStudyStats(ticket);
                final complete = stats.answered == ticket.questions.length;
                final failed = complete && !stats.passed;
                final tone = switch ((
                  stats.passed,
                  failed,
                  stats.correct > 0,
                )) {
                  (true, _, _) => colors.green,
                  (_, true, _) => colors.red,
                  (_, _, true) => colors.accent,
                  _ => colors.secondaryText,
                };
                final title = strings.testNumber(ticket.number);
                return Semantics(
                  label: title,
                  button: true,
                  child: Panel(
                    key: ValueKey('serbia-ticket-${ticket.number}'),
                    radius: AppDimensions.smallRadius,
                    color: stats.passed
                        ? colors.greenLight
                        : failed
                        ? colors.redLight
                        : colors.cardBackground,
                    padding: const EdgeInsets.symmetric(
                      horizontal: AppDimensions.spacingM,
                      vertical: 6,
                    ),
                    onTap: () {
                      controller.feedback();
                      openStudy(
                        context,
                        controller,
                        title: title,
                        questions: ticket.questions,
                        ticketNumber: ticket.number,
                      );
                    },
                    child: Row(
                      children: [
                        Text(
                          '№${ticket.number}',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.w600,
                            color: colors.primaryText,
                          ),
                        ),
                        const Spacer(),
                        _ProgressPill(
                          value: '${stats.correct}/${ticket.questions.length}',
                          tone: tone,
                          surface: tone.withValues(alpha: .12),
                        ),
                      ],
                    ),
                  ),
                );
              },
            );
          },
        ),
      ),
    );
  }
}

class _StudyCatalogue extends StatelessWidget {
  const _StudyCatalogue({
    required this.controller,
    required this.title,
    required this.child,
  });

  final SerbiaController controller;
  final String title;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return Scaffold(
      body: SafeArea(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1040),
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: Row(
                    children: [
                      Tooltip(
                        message: strings.back,
                        child: AppChromeIconButton(
                          icon: Icons.arrow_back_ios_new_rounded,
                          onTap: () {
                            controller.feedback();
                            Navigator.pop(context);
                          },
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingM),
                      Expanded(
                        child: Text(
                          title,
                          style: TextStyle(
                            fontSize: 28,
                            fontWeight: FontWeight.w600,
                            color: context.colors.primaryText,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                Expanded(child: child),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _ProgressPill extends StatelessWidget {
  const _ProgressPill({
    required this.value,
    required this.tone,
    required this.surface,
    this.padding = const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
  });

  final String value;
  final Color tone;
  final Color surface;
  final EdgeInsets padding;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: padding,
      decoration: BoxDecoration(
        color: surface,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        value,
        maxLines: 1,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: tone,
        ),
      ),
    );
  }
}

class SerbiaSavedQuestionsPage extends StatelessWidget {
  const SerbiaSavedQuestionsPage({
    super.key,
    required this.controller,
    required this.favorites,
  });
  final SerbiaController controller;
  final bool favorites;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final title = favorites ? strings.favorites : strings.mistakes;
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final ids = favorites
            ? controller.progress.favorites
            : controller.progress.mistakes;
        final questions = controller.catalog.questions
            .where((question) => ids.contains(question.id))
            .toList();
        return Scaffold(
          appBar: AppBar(title: Text(title)),
          body: questions.isEmpty
              ? Center(
                  child: EmptyState(
                    icon: favorites
                        ? Icons.star_border_rounded
                        : Icons.check_circle_outline_rounded,
                    title: favorites
                        ? strings.emptyFavorites
                        : strings.emptyMistakes,
                    detail: favorites
                        ? strings.emptyFavoritesDetail
                        : strings.emptyMistakesDetail,
                  ),
                )
              : PageList(
                  children: [
                    FilledButton(
                      onPressed: () => openStudy(
                        context,
                        controller,
                        title: title,
                        questions: questions,
                      ),
                      child: Text(strings.startPractice),
                    ),
                    const SizedBox(height: 14),
                    for (final (index, question) in questions.indexed) ...[
                      IconTile(
                        icon: favorites
                            ? Icons.star_outline_rounded
                            : Icons.help_outline,
                        title: question.question,
                        onTap: () => openStudy(
                          context,
                          controller,
                          title: title,
                          questions: questions,
                          firstIndex: index,
                        ),
                      ),
                      const SizedBox(height: 7),
                    ],
                  ],
                ),
        );
      },
    );
  }
}
