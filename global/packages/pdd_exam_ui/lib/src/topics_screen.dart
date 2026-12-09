import 'package:flutter/material.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_design/pdd_design.dart';

import 'exam_screen.dart';

class PddTopicsScreen extends StatelessWidget {
  final CountryConfig config;
  final String languageCode;
  final QuestionBank bank;

  const PddTopicsScreen({
    super.key,
    required this.config,
    required this.languageCode,
    required this.bank,
  });

  @override
  Widget build(BuildContext context) {
    final strings = config.stringsFor(languageCode);
    final grouped = bank.groupByTopic();

    return Scaffold(
      appBar: AppBar(title: Text(strings.topicsTitle)),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 620),
            child: ListView(
              padding: const EdgeInsets.all(AppDimensions.screenPadding),
              children: [
                for (final entry in grouped.entries) ...[
                  PddModeTile(
                    icon: Icons.menu_book_rounded,
                    title: entry.value.first
                        .contentFor(languageCode, config.defaultLanguageCode)
                        .topic,
                    subtitle: '${entry.value.length}',
                    onTap: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => PddExamScreen(
                            config: config,
                            languageCode: languageCode,
                            questions: entry.value,
                            isPractice: true,
                          ),
                        ),
                      );
                    },
                  ),
                  const SizedBox(height: AppDimensions.spacingM),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }
}
