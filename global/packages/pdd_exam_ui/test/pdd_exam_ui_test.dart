import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_core/pdd_core.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';

CountryConfig _testConfig() => CountryConfig(
  countryCode: 'test',
  flagEmoji: '🌍',
  bundleId: 'online.pdddrive.test',
  examRules: const ExamRules(
    questionCount: 1,
    duration: Duration(minutes: 10),
    maxMistakes: 0,
  ),
  officialSourceName: 'Test Transport Ministry',
  officialSourceUrl: 'https://example.gov',
  defaultLanguageCode: 'en',
  languages: const [
    LanguageOption(code: 'en', nativeName: 'English'),
    LanguageOption(code: 'he', nativeName: 'עברית', isRtl: true),
  ],
  stringsByLanguage: const {
    'en': PddUiStrings(
      appTitle: 'Test PDD',
      examTitle: 'Exam',
      examSubtitle: 'Start exam',
      practiceTitle: 'Practice',
      practiceSubtitle: 'All questions',
      topicsTitle: 'Topics',
      topicsSubtitle: 'By topic',
      languageLabel: 'Language',
      sourceLabel: 'Source',
      disclaimerText: 'Independent app, not affiliated with government.',
      questionCounter: 'Question',
      submitMulti: 'Submit',
      nextQuestion: 'Next',
      finishExam: 'Finish',
      passedTitle: 'Passed',
      failedTitle: 'Failed',
      expiredTitle: 'Time up',
      mistakesLabel: 'Mistakes',
      correctLabel: 'Correct',
      backHome: 'Home',
      leaveTitle: 'Leave?',
      leaveBody: 'Progress will be lost.',
      stayLabel: 'Stay',
      leaveLabel: 'Leave',
      explanationLabel: 'Explanation',
      emptyBankMessage: 'No questions',
    ),
    'he': PddUiStrings(
      appTitle: 'תיאוריה',
      examTitle: 'מבחן',
      examSubtitle: 'התחל מבחן',
      practiceTitle: 'תרגול',
      practiceSubtitle: 'כל השאלות',
      topicsTitle: 'נושאים',
      topicsSubtitle: 'לפי נושא',
      languageLabel: 'שפה',
      sourceLabel: 'מקור',
      disclaimerText: 'אפליקציה עצמאית, לא רשמית.',
      questionCounter: 'שאלה',
      submitMulti: 'אישור',
      nextQuestion: 'הבא',
      finishExam: 'סיום',
      passedTitle: 'עברת',
      failedTitle: 'נכשלת',
      expiredTitle: 'נגמר הזמן',
      mistakesLabel: 'טעויות',
      correctLabel: 'נכונות',
      backHome: 'בית',
      leaveTitle: 'לצאת?',
      leaveBody: 'ההתקדמות תאבד.',
      stayLabel: 'להישאר',
      leaveLabel: 'לצאת',
      explanationLabel: 'הסבר',
      emptyBankMessage: 'אין שאלות',
    ),
  },
  bankAssetPath: 'unused.json',
);

final _bank = QuestionBank(
  countryCode: 'test',
  version: '1.0',
  sourceName: 'Test',
  questions: [
    Question(
      id: 'q1',
      topicId: 'signs',
      correctIndices: const [0],
      translations: const {
        'en': LocalizedQuestionContent(
          text: 'What does a red light mean?',
          answers: ['Stop', 'Go'],
          explanation: 'Red means stop.',
          topic: 'Signs',
        ),
        'he': LocalizedQuestionContent(
          text: 'מה אומר אור אדום?',
          answers: ['עצור', 'סע'],
          explanation: 'אדום אומר עצור.',
          topic: 'תמרורים',
        ),
      },
    ),
  ],
);

void main() {
  testWidgets('renders disclaimer, switches to RTL Hebrew, and passes exam', (
    tester,
  ) async {
    await tester.pumpWidget(
      PddAppShell(
        config: _testConfig(),
        bankLoader: () async => _bank,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.textContaining('not affiliated'), findsOneWidget);
    expect(find.textContaining('https://example.gov'), findsOneWidget);

    // Switch to Hebrew RTL
    await tester.tap(find.text('עברית'));
    await tester.pumpAndSettle();
    final dir = tester.widget<Directionality>(find.byType(Directionality).first);
    expect(dir.textDirection, TextDirection.rtl);

    // Switch back to English and complete exam
    await tester.tap(find.text('English'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Exam'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Stop'));
    await tester.pumpAndSettle();
    expect(find.text('Passed'), findsOneWidget);
  });
}
