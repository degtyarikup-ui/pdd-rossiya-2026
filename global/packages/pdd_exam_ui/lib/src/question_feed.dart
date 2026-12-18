import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';
import 'study_progress.dart';

class QuestionFeed extends StatefulWidget {
  final List<Question> questions;
  final String language;
  final PddUiStrings strings;
  final StudyProgress progress;
  const QuestionFeed({
    super.key,
    required this.questions,
    required this.language,
    required this.strings,
    required this.progress,
  });
  @override
  State<QuestionFeed> createState() => _QuestionFeedState();
}

class _QuestionFeedState extends State<QuestionFeed> {
  final controller = PageController();
  late final deck = widget.questions.toList()..shuffle();
  final answers = <int, int>{};
  double overscroll = 0;
  bool forwardEdge(ScrollNotification event) {
    if (event is ScrollStartNotification) overscroll = 0;
    if (event is OverscrollNotification && event.dragDetails != null) {
      overscroll += event.overscroll;
      if (overscroll.abs() > 46 &&
          controller.page == controller.page!.round()) {
        final step = overscroll.isNegative ? -1 : 1;
        overscroll = 0;
        final next = controller.page!.round() + step;
        if (next >= 0) {
          controller.animateToPage(
            next,
            duration: const Duration(milliseconds: 260),
            curve: Curves.easeOut,
          );
        }
      }
    }
    return false;
  }

  @override
  void dispose() {
    controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final strings = widget.strings;
    return PageView.builder(
      controller: controller,
      scrollDirection: Axis.vertical,
      itemBuilder: (context, index) {
        final q = deck[index % deck.length];
        final content = q.translations[widget.language]!;
        final selected = answers[index];
        final saved = widget.progress.favorites.contains(q.id);
        return Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: NotificationListener<ScrollNotification>(
              onNotification: forwardEdge,
              child: SingleChildScrollView(
                physics: const ClampingScrollPhysics(),
                primary: false,
                padding: const EdgeInsets.symmetric(
                  horizontal: 16,
                  vertical: 8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            content.topic,
                            style: TextStyle(
                              color: c.accent,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ),
                        IconButton(
                          tooltip: strings.study!.favorites,
                          onPressed: () =>
                              setState(() => widget.progress.toggle(q.id)),
                          icon: Icon(
                            saved
                                ? Icons.star_rounded
                                : Icons.star_outline_rounded,
                            color: saved ? c.gold : c.secondaryText,
                          ),
                        ),
                      ],
                    ),
                    if (q.imageAsset != null)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 10),
                        child: Image.asset(
                          q.imageAsset!,
                          height: MediaQuery.sizeOf(context).height * .19,
                          fit: BoxFit.contain,
                        ),
                      ),
                    Text(
                      content.text,
                      style: const TextStyle(
                        fontWeight: FontWeight.w700,
                        fontSize: 18,
                        height: 1.24,
                      ),
                    ),
                    const SizedBox(height: 14),
                    for (final (i, text) in content.answers.indexed)
                      Padding(
                        padding: const EdgeInsets.only(bottom: 8),
                        child: PddAnswerTile(
                          index: i,
                          text: text,
                          state: selected == null
                              ? AnswerVisualState.idle
                              : q.correctIndices.contains(i)
                              ? AnswerVisualState.correct
                              : selected == i
                              ? AnswerVisualState.wrong
                              : AnswerVisualState.idle,
                          onTap: selected != null
                              ? null
                              : () => setState(() {
                                  answers[index] = i;
                                  widget.progress.answer(q, {i});
                                }),
                        ),
                      ),
                    IconButton(
                      onPressed: () => controller.nextPage(
                        duration: const Duration(milliseconds: 260),
                        curve: Curves.easeOut,
                      ),
                      tooltip: strings.nextQuestion,
                      icon: Icon(
                        Icons.keyboard_double_arrow_down_rounded,
                        color: c.accent,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
