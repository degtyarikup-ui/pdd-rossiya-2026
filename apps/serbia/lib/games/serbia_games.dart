import 'package:flutter/material.dart';
import 'package:pdd_ui/exam_hero.dart';

import '../l10n/gen/serbia_strings.dart';
import '../ui/controller.dart';
import '../ui/theme.dart';
import 'engine.dart';
import 'question_quiz.dart';
import 'round.dart';

class SerbiaGames extends StatefulWidget {
  const SerbiaGames({super.key, required this.controller});

  final SerbiaController controller;

  @override
  State<SerbiaGames> createState() => _SerbiaGamesState();
}

class _SerbiaGamesState extends State<SerbiaGames> {
  String _group = '';
  bool _launching = false;

  Future<void> _open(WidgetBuilder builder) async {
    if (_launching) return;
    _launching = true;
    try {
      await Navigator.of(
        context,
      ).push<void>(MaterialPageRoute(builder: builder));
    } finally {
      _launching = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final groups = widget.controller.catalog.signs;
    return ListenableBuilder(
      listenable: widget.controller,
      builder: (context, _) => PageList(
        children: [
          PageTitle(strings.games),
          const SizedBox(height: 17),
          LayoutBuilder(
            builder: (context, constraints) {
              const spacing = 12.0;
              final stacked =
                  constraints.maxWidth < 305 ||
                  MediaQuery.textScalerOf(context).scale(18) > 24;
              final width = stacked
                  ? constraints.maxWidth
                  : (constraints.maxWidth - spacing) / 2;
              return Wrap(
                spacing: spacing,
                runSpacing: spacing,
                children: [
                  for (final mode in SerbiaGameMode.values)
                    SizedBox(
                      width: width,
                      child: _GameTile(
                        id: mode.name,
                        title: mode.title(strings),
                        cover: Image.asset(
                          mode.cover,
                          fit: BoxFit.cover,
                          alignment: Alignment.topCenter,
                          excludeFromSemantics: true,
                        ),
                        best:
                            widget
                                .controller
                                .progress
                                .games[mode.name]
                                ?.bestScore ??
                            0,
                        onTap: () => _open(
                          (_) => SerbiaSignGameRound(
                            controller: widget.controller,
                            mode: mode,
                            group: _group.isEmpty ? null : _group,
                          ),
                        ),
                      ),
                    ),
                ],
              );
            },
          ),
          if (groups.length > 1) ...[
            const SizedBox(height: 16),
            InputDecorator(
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.filter_list_rounded),
              ),
              child: DropdownButtonHideUnderline(
                child: DropdownButton<String>(
                  key: const ValueKey('games-sign-group'),
                  value: _group,
                  isExpanded: true,
                  isDense: true,
                  items: [
                    DropdownMenuItem(
                      value: '',
                      child: Text(strings.gameAllGroups),
                    ),
                    for (final group in groups.keys)
                      DropdownMenuItem(value: group, child: Text(group)),
                  ],
                  onChanged: (group) {
                    if (group != null) setState(() => _group = group);
                  },
                ),
              ),
            ),
          ],
          if (widget.controller.catalog.questions.isNotEmpty) ...[
            const SizedBox(height: 16),
            _GameTile(
              id: serbiaQuestionQuizRecord,
              title: strings.gameQuestionQuiz,
              subtitle: strings.questionCount(
                widget.controller.catalog.questions.length,
              ),
              cover: const ColoredBox(
                color: Color(0xFF0875F0),
                child: Align(
                  alignment: Alignment(0.73, -0.75),
                  child: SizedBox.square(
                    dimension: 140,
                    child: PddExamHeroArtwork(
                      concept: ExamCardConcept.answerSheet,
                    ),
                  ),
                ),
              ),
              best:
                  widget
                      .controller
                      .progress
                      .games[serbiaQuestionQuizRecord]
                      ?.bestScore ??
                  0,
              onTap: () => _open(
                (_) => SerbiaQuestionQuiz(controller: widget.controller),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

class _GameTile extends StatelessWidget {
  const _GameTile({
    required this.id,
    required this.title,
    required this.cover,
    required this.best,
    required this.onTap,
    this.subtitle,
  });

  final String id;
  final String title;
  final String? subtitle;
  final Widget cover;
  final int best;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final record = '${strings.gameBest} $best';
    return Semantics(
      key: ValueKey('games-$id'),
      button: true,
      label: best > 0 ? '$title, $record' : title,
      onTap: onTap,
      excludeSemantics: true,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(20),
        child: Stack(
          alignment: Alignment.bottomLeft,
          children: [
            Positioned.fill(child: RepaintBoundary(child: cover)),
            const Positioned.fill(
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    stops: [0.30, 0.62, 1],
                    colors: [
                      Colors.transparent,
                      Color(0x39000A15),
                      Color(0xE6000A15),
                    ],
                  ),
                ),
              ),
            ),
            ConstrainedBox(
              constraints: const BoxConstraints(
                minHeight: 183,
                minWidth: double.infinity,
              ),
              child: Padding(
                padding: const EdgeInsets.fromLTRB(13, 98, 13, 13),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisAlignment: MainAxisAlignment.end,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        color: Colors.white,
                        fontSize: 17,
                        height: 1.15,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        subtitle!,
                        style: const TextStyle(
                          color: Colors.white70,
                          fontSize: 13,
                        ),
                      ),
                    ],
                    if (best > 0) ...[
                      const SizedBox(height: 5),
                      Row(
                        children: [
                          const Icon(
                            Icons.emoji_events_outlined,
                            color: Color(0xFFFFCF78),
                            size: 15,
                          ),
                          const SizedBox(width: 4),
                          Expanded(
                            child: Text(
                              record,
                              style: const TextStyle(
                                color: Colors.white,
                                fontSize: 12,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ],
                  ],
                ),
              ),
            ),
            Positioned.fill(
              child: Material(
                type: MaterialType.transparency,
                child: InkWell(onTap: onTap),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
