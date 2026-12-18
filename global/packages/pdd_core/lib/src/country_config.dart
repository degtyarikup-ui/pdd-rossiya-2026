import 'package:flutter/material.dart';

enum QuestionMode { singleChoice, trueFalse, multiChoice }

class ExamRules {
  final int questionCount;
  final Duration duration;
  final int maxMistakes;
  final QuestionMode mode;
  final bool stopOnMaxMistakes;

  const ExamRules({
    required this.questionCount,
    required this.duration,
    required this.maxMistakes,
    this.mode = QuestionMode.singleChoice,
    this.stopOnMaxMistakes = false,
  }) : assert(questionCount > 0),
       assert(maxMistakes >= 0);
}

class LanguageOption {
  final String code;
  final String nativeName;
  final bool isRtl;

  const LanguageOption({
    required this.code,
    required this.nativeName,
    this.isRtl = false,
  });

  Locale get locale => Locale(code);
  TextDirection get textDirection =>
      isRtl ? TextDirection.rtl : TextDirection.ltr;
}

typedef StudyLabels = ({
  String home,
  String feed,
  String tickets,
  String ticket,
  String favorites,
  String mistakes,
  String marathon,
  String resume,
  String restart,
  String progress,
  String emptyFavorites,
  String emptyMistakes,
  String done,
  String settings,
  String studySets,
});

class PddUiStrings {
  final StudyLabels? study;
  final String appTitle;
  final String examTitle;
  final String examSubtitle;
  final String practiceTitle;
  final String practiceSubtitle;
  final String topicsTitle;
  final String topicsSubtitle;
  final String languageLabel;
  final String licenseClassLabel;
  final String? sourceUrl;
  final String sourceLabel;
  final String disclaimerText;
  final String questionCounter;
  final String submitMulti;
  final String nextQuestion;
  final String finishExam;
  final String passedTitle;
  final String failedTitle;
  final String expiredTitle;
  final String mistakesLabel;
  final String correctLabel;
  final String backHome;
  final String leaveTitle;
  final String leaveBody;
  final String stayLabel;
  final String leaveLabel;
  final String explanationLabel;
  final String emptyBankMessage;

  const PddUiStrings({
    this.study,
    required this.appTitle,
    required this.examTitle,
    required this.examSubtitle,
    required this.practiceTitle,
    required this.practiceSubtitle,
    required this.topicsTitle,
    required this.topicsSubtitle,
    required this.languageLabel,
    this.licenseClassLabel = '',
    this.sourceUrl,
    required this.sourceLabel,
    required this.disclaimerText,
    required this.questionCounter,
    required this.submitMulti,
    required this.nextQuestion,
    required this.finishExam,
    required this.passedTitle,
    required this.failedTitle,
    required this.expiredTitle,
    required this.mistakesLabel,
    required this.correctLabel,
    required this.backHome,
    required this.leaveTitle,
    required this.leaveBody,
    required this.stayLabel,
    required this.leaveLabel,
    required this.explanationLabel,
    required this.emptyBankMessage,
  });
}

/// Complete declarative definition of a country app.
class CountryConfig {
  final String countryCode;
  final String flagEmoji;
  final String bundleId;
  final ExamRules examRules;
  final bool isRightHandDrive;
  final String officialSourceName;
  final String officialSourceUrl;
  final String defaultLanguageCode;
  final List<LanguageOption> languages;
  final Map<String, PddUiStrings> stringsByLanguage;
  final String bankAssetPath;
  final List<String> licenseClasses;
  final Color? accentOverride;

  CountryConfig({
    required this.countryCode,
    required this.flagEmoji,
    required this.bundleId,
    required this.examRules,
    required this.officialSourceName,
    required this.officialSourceUrl,
    required this.defaultLanguageCode,
    required this.languages,
    required this.stringsByLanguage,
    required this.bankAssetPath,
    this.licenseClasses = const [],
    this.isRightHandDrive = false,
    this.accentOverride,
  }) : assert(countryCode.trim().isNotEmpty, 'countryCode is required'),
       assert(
         officialSourceName.trim().isNotEmpty,
         'officialSourceName is required for store compliance',
       ),
       assert(
         officialSourceUrl.startsWith('https://'),
         'officialSourceUrl must be an HTTPS government URL',
       ),
       assert(languages.isNotEmpty, 'At least one language is required'),
       assert(
         stringsByLanguage.containsKey(defaultLanguageCode),
         'stringsByLanguage must contain defaultLanguageCode',
       ) {
    for (final entry in stringsByLanguage.entries) {
      if (entry.value.disclaimerText.trim().isEmpty) {
        throw ArgumentError(
          'disclaimerText must be non-empty for language "${entry.key}"',
        );
      }
    }
  }

  LanguageOption languageFor(String code) {
    return languages.firstWhere(
      (l) => l.code == code,
      orElse: () => languages.first,
    );
  }

  PddUiStrings stringsFor(String code) {
    return stringsByLanguage[code] ?? stringsByLanguage[defaultLanguageCode]!;
  }
}
