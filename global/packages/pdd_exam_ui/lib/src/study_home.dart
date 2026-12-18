import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';
import 'exam_screen.dart';
import 'question_feed.dart';
import 'study_progress.dart';

class StudyHome extends StatefulWidget {
  final CountryConfig config;
  final String lang, license;
  final Future<QuestionBank> future;
  final ValueChanged<String> onLanguage, onClass;
  final VoidCallback toggleTheme;
  final String? Function(String)? read;
  final void Function(String, String)? write;
  const StudyHome({
    super.key,
    required this.config,
    required this.lang,
    required this.license,
    required this.future,
    required this.onLanguage,
    required this.onClass,
    required this.toggleTheme,
    this.read,
    this.write,
  });
  @override
  State<StudyHome> createState() => _StudyHomeState();
}

class _StudyHomeState extends State<StudyHome> {
  int tab = 0;
  bool visitedFeed = false;
  PddUiStrings get s => widget.config.stringsFor(widget.lang);
  StudyLabels get t => s.study!;
  final records = <String, StudyProgress>{};
  StudyProgress get progress {
    final key = '${widget.config.countryCode}.${widget.lang}.${widget.license}';
    return records.putIfAbsent(
      key,
      () => StudyProgress(key, read: widget.read, write: widget.write),
    );
  }

  @override
  void dispose() {
    for (final record in records.values) {
      record.dispose();
    }
    super.dispose();
  }

  void openSession(
    BuildContext context,
    List<Question> questions,
    String title, {
    bool exam = false,
    bool marathon = false,
  }) {
    if (questions.isEmpty) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(
            content: Text(
              title == t.mistakes ? t.emptyMistakes : t.emptyFavorites,
            ),
          ),
        );
      return;
    }
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => PddExamScreen(
          config: widget.config,
          languageCode: widget.lang,
          questions: questions,
          isPractice: !exam,
          progress: progress,
          title: title,
          marathon: marathon,
        ),
      ),
    );
  }

  void groups(QuestionBank bank, {required bool tickets}) {
    final size = widget.config.examRules.questionCount;
    final groups = tickets
        ? [
            for (int i = 0; i < bank.questions.length; i += size)
              bank.questions.skip(i).take(size).toList(),
          ]
        : bank.groupByTopic().values.toList();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (context) => Scaffold(
          appBar: AppBar(
            title: Text(tickets ? t.tickets : s.topicsTitle),
            bottom: tickets
                ? PreferredSize(
                    preferredSize: const Size.fromHeight(32),
                    child: Padding(
                      padding: const EdgeInsets.only(bottom: 8),
                      child: Text(t.studySets),
                    ),
                  )
                : null,
          ),
          body: SafeArea(
            child: ListenableBuilder(
              listenable: progress,
              builder: (context, _) => ListView.separated(
                padding: const EdgeInsets.all(16),
                separatorBuilder: (_, _) => const SizedBox(height: 10),
                itemCount: groups.length,
                itemBuilder: (context, i) {
                  final items = groups[i];
                  final name = tickets
                      ? '${t.ticket} ${i + 1}'
                      : items.first.translations[widget.lang]!.topic;
                  final done = items
                      .where((q) => progress.mastered.contains(q.id))
                      .length;
                  return PddModeTile(
                    icon: done == items.length
                        ? Icons.check_circle
                        : tickets
                        ? Icons.confirmation_number_outlined
                        : Icons.menu_book_rounded,
                    title: name,
                    subtitle: '${t.progress} · $done / ${items.length}',
                    onTap: () => openSession(context, items, name),
                  );
                },
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> runMarathon(QuestionBank bank) async {
    bool? restart = false;
    if (progress.choices.isNotEmpty) {
      restart = await showDialog<bool>(
        context: context,
        builder: (ctx) => AlertDialog(
          title: Text(t.marathon),
          content: Text(
            '${progress.choices.length} / ${progress.order.length}',
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx, true),
              child: Text(t.restart),
            ),
            FilledButton(
              onPressed: () => Navigator.pop(ctx, false),
              child: Text(t.resume),
            ),
          ],
        ),
      );
    }
    if (mounted && restart != null) {
      openSession(
        context,
        progress.marathon(bank.questions, restart: restart),
        t.marathon,
        marathon: true,
      );
    }
  }

  Widget mode(
    String label,
    IconData icon,
    Color color,
    VoidCallback action, {
    int? count,
  }) {
    final c = context.colors;
    return Material(
      color: c.cardBackground,
      borderRadius: BorderRadius.circular(20),
      child: InkWell(
        borderRadius: BorderRadius.circular(20),
        onTap: action,
        child: Padding(
          padding: const EdgeInsets.all(14),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Row(
                children: [
                  Icon(icon, size: 29, color: color),
                  const Spacer(),
                  if (count != null)
                    Container(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 9,
                        vertical: 3,
                      ),
                      decoration: BoxDecoration(
                        color: color.withValues(alpha: .12),
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Text(
                        '$count',
                        style: TextStyle(
                          fontWeight: FontWeight.w700,
                          color: color,
                        ),
                      ),
                    ),
                ],
              ),
              const SizedBox(height: 9),
              Text(
                label,
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: 16,
                  color: c.primaryText,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget dashboard(QuestionBank bank) {
    final c = context.colors;
    final questions = bank.questions;
    List<Question> subset(Set<String> ids) =>
        questions.where((q) => ids.contains(q.id)).toList();
    final learned = subset(progress.mastered).length;
    final mistakes = subset(progress.mistakes);
    final favorites = subset(progress.favorites);
    final ratio = questions.isEmpty ? 0.0 : learned / questions.length;
    final cards = [
      mode(
        s.topicsTitle,
        Icons.layers_rounded,
        c.accent,
        () => groups(bank, tickets: false),
      ),
      mode(
        t.tickets,
        Icons.confirmation_number_rounded,
        c.accent,
        () => groups(bank, tickets: true),
      ),
      mode(
        t.mistakes,
        Icons.cancel_rounded,
        c.red,
        () => openSession(context, mistakes, t.mistakes),
        count: mistakes.length,
      ),
      mode(
        t.favorites,
        Icons.star_rounded,
        c.gold,
        () => openSession(context, favorites, t.favorites),
        count: favorites.length,
      ),
      mode(
        s.practiceTitle,
        Icons.school_rounded,
        c.green,
        () => openSession(context, questions, s.practiceTitle),
      ),
      mode(
        t.marathon,
        Icons.flag_rounded,
        c.accent,
        () => runMarathon(bank),
        count: progress.choices.isEmpty ? null : progress.choices.length,
      ),
    ];
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(16, 6, 16, 22),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 600),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Wrap(
                spacing: 6,
                children: [
                  for (final lang in widget.config.languages)
                    ChoiceChip(
                      side: BorderSide.none,
                      backgroundColor: c.gray,
                      label: Text(
                        lang.nativeName,
                        style: TextStyle(
                          fontFamily: lang.isRtl ? 'sans-serif' : null,
                        ),
                      ),
                      selected: lang.code == widget.lang,
                      showCheckmark: false,
                      onSelected: (_) => widget.onLanguage(lang.code),
                    ),
                ],
              ),
              const SizedBox(height: 8),
              Container(
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.cardBackground,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: Text(
                            t.progress,
                            style: const TextStyle(
                              fontWeight: FontWeight.bold,
                              fontSize: 17,
                            ),
                          ),
                        ),
                        Text(
                          '$learned / ${questions.length}',
                          style: TextStyle(color: c.secondaryText),
                        ),
                        const SizedBox(width: 12),
                        Text(
                          '${(ratio * 100).floor()}%',
                          style: TextStyle(
                            color: c.accent,
                            fontWeight: FontWeight.w800,
                            fontSize: 18,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    LinearProgressIndicator(
                      value: ratio,
                      minHeight: 8,
                      borderRadius: BorderRadius.circular(5),
                      color: c.green,
                      backgroundColor: c.gray,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final code in widget.config.licenseClasses)
                          Expanded(
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 2,
                              ),
                              child: ChoiceChip(
                                side: BorderSide.none,
                                backgroundColor: c.gray,
                                padding: EdgeInsets.zero,
                                labelPadding: EdgeInsets.zero,
                                showCheckmark: false,
                                label: Center(
                                  child: Text(
                                    code,
                                    textDirection: TextDirection.ltr,
                                  ),
                                ),
                                selected: widget.license == code,
                                onSelected: (_) => widget.onClass(code),
                              ),
                            ),
                          ),
                      ],
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 12),
              if (questions.isEmpty)
                Text(s.emptyBankMessage)
              else ...[
                PddModeTile(
                  primary: true,
                  icon: Icons.assignment_turned_in_rounded,
                  title: s.examTitle,
                  subtitle: s.examSubtitle,
                  onTap: () => openSession(
                    context,
                    bank.sampleForExam(widget.config.examRules.questionCount),
                    s.examTitle,
                    exam: true,
                  ),
                ),
                for (int i = 0; i < cards.length; i += 2)
                  Padding(
                    padding: const EdgeInsets.only(top: 12),
                    child: IntrinsicHeight(
                      child: Row(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Expanded(child: cards[i]),
                          const SizedBox(width: 12),
                          Expanded(child: cards[i + 1]),
                        ],
                      ),
                    ),
                  ),
              ],
              const SizedBox(height: 18),
              PddDisclaimerCard(
                disclaimerText: s.disclaimerText,
                sourceLabel:
                    '${s.sourceLabel} (${widget.config.officialSourceName})',
                sourceUrl: s.sourceUrl ?? widget.config.officialSourceUrl,
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Scaffold(
      appBar: AppBar(
        title: Text(tab == 0 ? s.appTitle : '${t.feed} · ${widget.license}'),
        actions: [
          IconButton(
            onPressed: widget.toggleTheme,
            icon: Icon(
              c.isDark ? Icons.light_mode_rounded : Icons.dark_mode_outlined,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<QuestionBank>(
          future: widget.future,
          builder: (context, snapshot) {
            if (snapshot.hasError) {
              return Center(child: Text(s.emptyBankMessage));
            }
            if (!snapshot.hasData) {
              return const Center(child: CircularProgressIndicator());
            }
            final bank = snapshot.requireData.forLicenseClass(
              widget.lang,
              widget.license,
            );
            return IndexedStack(
              index: tab,
              children: [
                ListenableBuilder(
                  listenable: progress,
                  builder: (_, _) => dashboard(bank),
                ),
                if (visitedFeed && bank.questions.isNotEmpty)
                  QuestionFeed(
                    key: ValueKey(progress.key),
                    questions: bank.questions,
                    language: widget.lang,
                    strings: s,
                    progress: progress,
                  )
                else
                  Center(child: Text(s.emptyBankMessage)),
              ],
            );
          },
        ),
      ),
      bottomNavigationBar: NavigationBar(
        height: 66,
        selectedIndex: tab,
        indicatorColor: c.lightAccent,
        backgroundColor: c.cardBackground,
        onDestinationSelected: (index) => setState(() {
          tab = index;
          if (index == 1) visitedFeed = true;
        }),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: Icon(Icons.home_rounded, color: c.accent),
            label: t.home,
          ),
          NavigationDestination(
            icon: const Icon(Icons.view_day_outlined),
            selectedIcon: Icon(Icons.view_day_rounded, color: c.accent),
            label: t.feed,
          ),
        ],
      ),
    );
  }
}
