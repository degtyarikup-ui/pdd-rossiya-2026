import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';

import 'exam_screen.dart';
import 'topics_screen.dart';

class PddHomeScreen extends StatelessWidget {
  final CountryConfig config;
  final String languageCode;
  final Future<QuestionBank> bankFuture;
  final ValueChanged<String> onLanguageChanged;
  final VoidCallback onToggleTheme;

  const PddHomeScreen({
    super.key,
    required this.config,
    required this.languageCode,
    required this.bankFuture,
    required this.onLanguageChanged,
    required this.onToggleTheme,
  });

  @override
  Widget build(BuildContext context) {
    final strings = config.stringsFor(languageCode);
    final c = context.colors;

    return Scaffold(
      appBar: AppBar(
        title: Text('${config.flagEmoji} ${strings.appTitle}'),
        actions: [
          IconButton(
            tooltip: 'Theme',
            onPressed: onToggleTheme,
            icon: Icon(
              c.isDark ? Icons.light_mode_rounded : Icons.dark_mode_rounded,
            ),
          ),
        ],
      ),
      body: SafeArea(
        child: FutureBuilder<QuestionBank>(
          future: bankFuture,
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting) {
              return const Center(child: CircularProgressIndicator());
            }
            if (snapshot.hasError) {
              return Center(
                child: Padding(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  child: Text(
                    'Failed to load bank: ${snapshot.error}',
                    textAlign: TextAlign.center,
                  ),
                ),
              );
            }
            final bank = snapshot.data;
            final hasQuestions = bank != null && bank.questions.isNotEmpty;

            return Center(
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 620),
                child: ListView(
                  padding: const EdgeInsets.all(AppDimensions.screenPadding),
                  children: [
                    if (config.languages.length > 1) ...[
                      Wrap(
                        spacing: 8,
                        runSpacing: 8,
                        children: [
                          for (final lang in config.languages)
                            ChoiceChip(
                              label: Text(lang.nativeName),
                              selected: lang.code == languageCode,
                              onSelected: (_) => onLanguageChanged(lang.code),
                            ),
                        ],
                      ),
                      const SizedBox(height: AppDimensions.spacingL),
                    ],
                    if (!hasQuestions)
                      Card(
                        child: Padding(
                          padding: const EdgeInsets.all(AppDimensions.spacingL),
                          child: Text(strings.emptyBankMessage),
                        ),
                      )
                    else ...[
                      PddModeTile(
                        primary: true,
                        icon: Icons.assignment_turned_in_rounded,
                        title: strings.examTitle,
                        subtitle: strings.examSubtitle,
                        onTap: () {
                          final sample = bank.sampleForExam(
                            config.examRules.questionCount,
                          );
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PddExamScreen(
                                config: config,
                                languageCode: languageCode,
                                questions: sample,
                                isPractice: false,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      PddModeTile(
                        icon: Icons.school_rounded,
                        title: strings.practiceTitle,
                        subtitle: strings.practiceSubtitle,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PddExamScreen(
                                config: config,
                                languageCode: languageCode,
                                questions: bank.questions,
                                isPractice: true,
                              ),
                            ),
                          );
                        },
                      ),
                      const SizedBox(height: AppDimensions.spacingM),
                      PddModeTile(
                        icon: Icons.category_rounded,
                        title: strings.topicsTitle,
                        subtitle: strings.topicsSubtitle,
                        onTap: () {
                          Navigator.of(context).push(
                            MaterialPageRoute<void>(
                              builder: (_) => PddTopicsScreen(
                                config: config,
                                languageCode: languageCode,
                                bank: bank,
                              ),
                            ),
                          );
                        },
                      ),
                    ],
                    const SizedBox(height: AppDimensions.spacingXXL),
                    PddDisclaimerCard(
                      disclaimerText: strings.disclaimerText,
                      sourceLabel:
                          '${strings.sourceLabel} (${config.officialSourceName})',
                      sourceUrl: config.officialSourceUrl,
                    ),
                  ],
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}
