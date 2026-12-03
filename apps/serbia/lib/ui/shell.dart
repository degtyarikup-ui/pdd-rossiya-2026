import 'package:flutter/material.dart';

import '../l10n/gen/serbia_strings.dart';
import 'controller.dart';
import 'quiz.dart';
import 'reference.dart';
import 'settings.dart';
import 'theme.dart';

class SerbiaShell extends StatefulWidget {
  const SerbiaShell({super.key, required this.controller});

  final SerbiaController controller;

  @override
  State<SerbiaShell> createState() => _SerbiaShellState();
}

class _SerbiaShellState extends State<SerbiaShell> {
  int _index = 0;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final controller = widget.controller;
    final destinations = [
      NavigationDestination(
        icon: const Icon(Icons.school_outlined),
        selectedIcon: const Icon(Icons.school_rounded),
        label: strings.study,
      ),
      NavigationDestination(
        icon: const Icon(Icons.menu_book_outlined),
        selectedIcon: const Icon(Icons.menu_book_rounded),
        label: strings.reference,
      ),
      NavigationDestination(
        icon: const Icon(Icons.insert_chart_outlined_rounded),
        selectedIcon: const Icon(Icons.insert_chart_rounded),
        label: strings.progress,
      ),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: IndexedStack(
          index: _index,
          children: [
            _Home(controller: controller),
            ReferenceLanding(catalog: controller.catalog),
            _ProgressPage(controller: controller),
          ],
        ),
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (index) {
          controller.feedback();
          setState(() => _index = index);
        },
        destinations: destinations,
      ),
    );
  }
}

class _Home extends StatelessWidget {
  const _Home({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final catalog = controller.catalog;
    final progress = controller.progress;
    return PageList(
      children: [
        PageTitle(
          strings.study,
          trailing: _SettingsButton(controller: controller),
        ),
        const SizedBox(height: 14),
        _LearningProgress(controller: controller),
        const SizedBox(height: 12),
        if (progress.session case final session?) ...[
          IconTile(
            icon: Icons.play_circle_outline,
            title: session.kind == 'exam'
                ? strings.resume
                : strings.resumeSession,
            subtitle: session.title,
            onTap: () => resumeStudy(context, controller, session),
          ),
          const SizedBox(height: 12),
        ],
        _ExamHero(onTap: () => openExamIntro(context, controller)),
        const SizedBox(height: 12),
        LayoutBuilder(
          builder: (context, constraints) {
            final cards = [
              _ModeCard(
                name: 'topics',
                title: strings.topics,
                onTap: () => _open(context, _Topics(controller: controller)),
              ),
              _ModeCard(
                name: 'tickets',
                title: strings.tests,
                onTap: () => _open(context, _Tests(controller: controller)),
              ),
              _ModeCard(
                name: 'errors',
                title: strings.mistakes,
                count: progress.mistakes
                    .where(catalog.questionById.containsKey)
                    .length,
                onTap: () => _open(
                  context,
                  _SavedQuestions(controller: controller, favorites: false),
                ),
              ),
              _ModeCard(
                name: 'favorites',
                title: strings.favorites,
                count: progress.favorites
                    .where(catalog.questionById.containsKey)
                    .length,
                onTap: () => _open(
                  context,
                  _SavedQuestions(controller: controller, favorites: true),
                ),
              ),
            ];
            final crossAxisCount = constraints.maxWidth >= 620 ? 4 : 2;
            final tileWidth =
                (constraints.maxWidth - (crossAxisCount - 1) * 12) /
                crossAxisCount;
            return Wrap(
              spacing: 12,
              runSpacing: 12,
              children: [
                for (final card in cards)
                  SizedBox(width: tileWidth, child: card),
              ],
            );
          },
        ),
        const SizedBox(height: 12),
        IconTile(
          icon: Icons.route_rounded,
          title: strings.marathon,
          subtitle: strings.marathonDetail,
          onTap: () => _open(context, _Marathon(controller: controller)),
        ),
      ],
    );
  }
}

class _SettingsButton extends StatelessWidget {
  const _SettingsButton({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return IconButton.filledTonal(
      tooltip: strings.settings,
      icon: const Icon(Icons.settings_outlined),
      onPressed: () =>
          _open(context, SerbiaSettingsPage(controller: controller)),
    );
  }
}

class _LearningProgress extends StatelessWidget {
  const _LearningProgress({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final questionById = controller.catalog.questionById;
    final progress = controller.progress;
    final answered = progress.questions.entries.where(
      (entry) => questionById.containsKey(entry.key),
    );
    final correct = answered.where((entry) => entry.value.isCorrect).length;
    final total = questionById.length;
    final streak = progress.streak.current;
    final value = total == 0 ? 0.0 : correct / total;
    return Panel(
      child: Column(
        children: [
          Row(
            children: [
              SizedBox.square(
                dimension: 64,
                child: Stack(
                  fit: StackFit.expand,
                  children: [
                    CircularProgressIndicator(
                      value: value,
                      strokeWidth: 6,
                      backgroundColor: context.colors.gray,
                      strokeCap: StrokeCap.round,
                      semanticsLabel: strings.progress,
                    ),
                    Center(
                      child: Text(
                        '${(value * 100).round()}%',
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w800,
                          letterSpacing: -0.6,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 15),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      strings.progress,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.w800,
                        letterSpacing: -0.45,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      strings.category,
                      style: TextStyle(
                        color: context.scheme.onSurfaceVariant,
                        fontSize: 13,
                      ),
                    ),
                  ],
                ),
              ),
              Tooltip(
                message: strings.days(streak),
                child: Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 8,
                  ),
                  decoration: BoxDecoration(
                    color: context.colors.goldLightSurface,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(
                        Icons.local_fire_department_rounded,
                        color: context.colors.gold,
                        size: 19,
                      ),
                      const SizedBox(width: 3),
                      Text(
                        '$streak',
                        style: const TextStyle(fontWeight: FontWeight.w800),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 13),
          Divider(color: context.colors.divider, height: 1),
          const SizedBox(height: 12),
          Row(
            children: [
              Expanded(
                child: _Measure(
                  label: strings.solved,
                  value: strings.questionsDone(correct, total),
                ),
              ),
              Expanded(
                child: _Measure(
                  label: strings.mistakes,
                  value: '${answered.length - correct}',
                ),
              ),
              Expanded(
                child: _Measure(
                  label: strings.passedExams,
                  value:
                      '${progress.exams.where((exam) => exam.passed).length}',
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _Measure extends StatelessWidget {
  const _Measure({required this.label, required this.value});
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          value,
          style: const TextStyle(fontSize: 16, fontWeight: FontWeight.w800),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: context.scheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }
}

class _ExamHero extends StatelessWidget {
  const _ExamHero({required this.onTap});
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return Panel(
      onTap: onTap,
      color: const Color(0xFF0062D5),
      padding: EdgeInsets.zero,
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 146),
        child: Stack(
          children: [
            const Positioned(
              right: 8,
              bottom: 0,
              child: IgnorePointer(
                child: SizedBox(
                  width: 118,
                  height: 109,
                  child: CustomPaint(painter: _ExamArtwork()),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(17, 15, 15, 19),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Wrap(
                    spacing: 5,
                    runSpacing: 5,
                    children: [
                      _HeroBadge(strings.questionCount(41)),
                      _HeroBadge(strings.minutes(45)),
                    ],
                  ),
                  const SizedBox(height: 26),
                  Padding(
                    padding: const EdgeInsets.only(right: 92),
                    child: Text(
                      strings.practiceExam,
                      style: const TextStyle(
                        fontSize: 28,
                        height: 1.12,
                        letterSpacing: -0.6,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        fontFamily: 'Onest',
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _HeroBadge extends StatelessWidget {
  const _HeroBadge(this.label);
  final String label;

  @override
  Widget build(BuildContext context) {
    return DecoratedBox(
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.20),
        borderRadius: BorderRadius.circular(999),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 9),
        child: Text(
          label,
          style: const TextStyle(
            color: Colors.white,
            fontWeight: FontWeight.w700,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

class _ExamArtwork extends CustomPainter {
  const _ExamArtwork();

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.scale(size.width / 118, size.height / 109);
    final paint = Paint();
    paint.color = const Color(0xFF0047A9).withValues(alpha: .64);
    canvas.drawOval(const Rect.fromLTWH(10, 88, 92, 16), paint);
    canvas.translate(58, 53);
    canvas.rotate(0.23);
    paint.color = const Color(0xFF6FABFB);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-31, -40, 68, 82),
        const Radius.circular(10),
      ),
      paint,
    );
    paint.color = const Color(0xFFF7FBFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-37, -44, 64, 82),
        const Radius.circular(9),
      ),
      paint,
    );
    paint.color = const Color(0xFFBEDBFF);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        const Rect.fromLTWH(-22, -33, 32, 5),
        const Radius.circular(3),
      ),
      paint,
    );
    paint.strokeCap = StrokeCap.round;
    for (final y in [-17.0, 1.0, 19.0]) {
      paint.style = PaintingStyle.fill;
      paint.color = const Color(0xFFDDEBFE);
      canvas.drawCircle(Offset(-24, y), 5.1, paint);
      canvas.drawRRect(
        RRect.fromRectAndRadius(
          Rect.fromLTWH(-13, y - 2, 29, 4),
          const Radius.circular(3),
        ),
        paint,
      );
    }
    paint.color = const Color(0xFF0E73E7);
    paint.style = PaintingStyle.stroke;
    paint.strokeWidth = 2;
    final tick = Path()
      ..moveTo(-27, -17)
      ..lineTo(-25, -15)
      ..lineTo(-21, -20);
    canvas.drawPath(tick, paint);
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _ExamArtwork oldDelegate) => false;
}

class _ModeCard extends StatelessWidget {
  const _ModeCard({
    required this.name,
    required this.title,
    this.count,
    required this.onTap,
  });
  final String name;
  final String title;
  final int? count;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Panel(
      onTap: onTap,
      padding: const EdgeInsets.fromLTRB(14, 9, 12, 13),
      child: ConstrainedBox(
        constraints: const BoxConstraints(minHeight: 77),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Image.asset(
                  'assets/images/home_icon_$name.png',
                  width: 47,
                  height: 47,
                  excludeFromSemantics: true,
                ),
                const Spacer(),
                if (count != null)
                  Text(
                    '$count',
                    style: TextStyle(
                      color: context.scheme.onSurfaceVariant,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                const SizedBox(width: 4),
                Icon(
                  Icons.chevron_right_rounded,
                  size: 19,
                  color: context.scheme.onSurfaceVariant,
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              title,
              style: const TextStyle(
                fontSize: 17,
                fontWeight: FontWeight.w700,
                letterSpacing: -0.25,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _Topics extends StatelessWidget {
  const _Topics({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final icons = [
      Icons.route_outlined,
      Icons.traffic_outlined,
      Icons.person_outline,
      Icons.directions_car_outlined,
      Icons.menu_book_outlined,
      Icons.gavel_outlined,
      Icons.warning_amber_rounded,
    ];
    return Scaffold(
      appBar: AppBar(title: Text(strings.topics)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          final topics = controller.catalog.topics;
          return PageList(
            children: [
              for (final (index, topic) in topics.indexed) ...[
                IconTile(
                  icon: icons[index % icons.length],
                  title: topic.name,
                  subtitle: strings.questionCount(topic.questions.length),
                  value:
                      '${topic.questions.where((q) => controller.progress.questions[q.id]?.isCorrect ?? false).length}',
                  onTap: () => openStudy(
                    context,
                    controller,
                    title: topic.name,
                    questions: topic.questions,
                  ),
                ),
                const SizedBox(height: 8),
              ],
            ],
          );
        },
      ),
    );
  }
}

class _Tests extends StatelessWidget {
  const _Tests({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return Scaffold(
      appBar: AppBar(title: Text(strings.tests)),
      body: ListenableBuilder(
        listenable: controller,
        builder: (context, _) {
          return PageList(
            children: [
              LayoutBuilder(
                builder: (context, constraints) {
                  final columns = constraints.maxWidth > 600 ? 4 : 2;
                  final width =
                      (constraints.maxWidth - (columns - 1) * 10) / columns;
                  return Wrap(
                    spacing: 10,
                    runSpacing: 10,
                    children: [
                      for (final ticket in controller.catalog.tickets)
                        SizedBox(
                          width: width,
                          child: Panel(
                            radius: 16,
                            onTap: () => openStudy(
                              context,
                              controller,
                              title: strings.testNumber(ticket.number),
                              questions: ticket.questions,
                              ticketNumber: ticket.number,
                            ),
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  strings.testNumber(ticket.number),
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w800,
                                  ),
                                ),
                                const SizedBox(height: 5),
                                Text(
                                  strings.questionsDone(
                                    ticket.questions
                                        .where(
                                          (question) =>
                                              controller
                                                  .progress
                                                  .questions[question.id]
                                                  ?.isCorrect ??
                                              false,
                                        )
                                        .length,
                                    ticket.questions.length,
                                  ),
                                  style: TextStyle(
                                    fontSize: 13,
                                    color: context.scheme.onSurfaceVariant,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                    ],
                  );
                },
              ),
            ],
          );
        },
      ),
    );
  }
}

class _SavedQuestions extends StatelessWidget {
  const _SavedQuestions({required this.controller, required this.favorites});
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

class _Marathon extends StatelessWidget {
  const _Marathon({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final questions = controller.catalog.questions
        .where(
          (q) => !(controller.progress.questions[q.id]?.isCorrect ?? false),
        )
        .toList();
    return Scaffold(
      appBar: AppBar(title: Text(strings.marathon)),
      body: PageList(
        children: [
          Panel(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  strings.marathonDetail,
                  style: const TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 6),
                Text(
                  questions.isEmpty
                      ? strings.allPracticed
                      : strings.questionCount(questions.length),
                ),
                if (questions.isNotEmpty) ...[
                  const SizedBox(height: 16),
                  FilledButton(
                    onPressed: () => openStudy(
                      context,
                      controller,
                      title: strings.marathon,
                      questions: questions,
                    ),
                    child: Text(strings.startPractice),
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ProgressPage extends StatelessWidget {
  const _ProgressPage({required this.controller});
  final SerbiaController controller;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final progress = controller.progress;
    final exams = [...progress.exams]
      ..sort((a, b) => b.completedAt.compareTo(a.completedAt));
    final now = DateTime.now();
    final activeDays = progress.streak.activeDays;
    final localizations = MaterialLocalizations.of(context);
    return PageList(
      children: [
        PageTitle(
          strings.progress,
          trailing: _SettingsButton(controller: controller),
        ),
        const SizedBox(height: 14),
        _LearningProgress(controller: controller),
        const SizedBox(height: 12),
        Panel(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                strings.streak,
                style: const TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w800,
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  Expanded(
                    child: _Measure(
                      label: strings.streak,
                      value: strings.days(progress.streak.current),
                    ),
                  ),
                  Expanded(
                    child: _Measure(
                      label: strings.longestStreak,
                      value: strings.days(progress.streak.longest),
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 15),
              Text(
                strings.thisWeek,
                style: TextStyle(
                  color: context.scheme.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (var offset = 6; offset >= 0; offset--)
                    _ActivityDay(
                      date: DateTime(now.year, now.month, now.day - offset),
                      activeDays: activeDays,
                    ),
                ],
              ),
            ],
          ),
        ),
        const SizedBox(height: 8),
        SectionTitle(strings.examHistory),
        if (exams.isEmpty)
          Panel(child: Text(strings.noExamHistory))
        else
          for (final result in exams) ...[
            IconTile(
              icon: result.passed
                  ? Icons.check_circle_outline
                  : Icons.highlight_off_rounded,
              symbolColor: result.passed
                  ? context.colors.green
                  : context.scheme.error,
              title: result.passed ? strings.examPassed : strings.examFailed,
              subtitle: localizations.formatShortDate(
                result.completedAt.toLocal(),
              ),
              value: result.earnedPoints == null || result.maxPoints == null
                  ? null
                  : strings.scoreValue(result.earnedPoints!, result.maxPoints!),
            ),
            const SizedBox(height: 7),
          ],
      ],
    );
  }
}

class _ActivityDay extends StatelessWidget {
  const _ActivityDay({required this.date, required this.activeDays});
  final DateTime date;
  final Set<DateTime> activeDays;

  @override
  Widget build(BuildContext context) {
    final active = activeDays.any(
      (day) => DateUtils.isSameDay(day.toLocal(), date),
    );
    final localizations = MaterialLocalizations.of(context);
    return Tooltip(
      message: localizations.formatFullDate(date),
      child: Container(
        width: 32,
        height: 32,
        alignment: Alignment.center,
        decoration: BoxDecoration(
          color: active ? context.colors.goldLightSurface : context.colors.gray,
          borderRadius: BorderRadius.circular(9),
        ),
        child: Text(
          '${date.day}',
          style: TextStyle(
            fontWeight: FontWeight.w700,
            color: active
                ? context.scheme.onSurface
                : context.scheme.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ),
    );
  }
}

Future<void> _open(BuildContext context, Widget page) {
  return Navigator.of(
    context,
  ).push<void>(MaterialPageRoute(builder: (_) => page));
}
