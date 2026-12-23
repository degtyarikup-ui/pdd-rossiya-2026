import 'dart:convert';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_israel/data/models/app_settings.dart';
import 'package:pdd_israel/l10n/l10n.dart';

void main() {
  test(
    'All interface messages have a translation and keep format arguments',
    () {
      final catalogs = <String, Map<String, dynamic>>{
        for (final lang in ['ru', 'en', 'he'])
          lang:
              jsonDecode(File('lib/l10n/app_$lang.arb').readAsStringSync())
                  as Map<String, dynamic>,
      };
      final template = catalogs['ru']!;
      final messages = template.keys.where((k) => !k.startsWith('@')).toSet();
      expect(
        AppLocalizations.supportedLocales.map((l) => l.languageCode),
        unorderedEquals(catalogs.keys),
      );
      for (final entry in catalogs.entries) {
        final strings = entry.value;
        expect(strings['@@locale'], entry.key);
        expect(
          strings.keys.where((k) => !k.startsWith('@')),
          unorderedEquals(messages),
        );
        for (final k in messages) {
          final text = strings[k] as String;
          expect(text.trim(), isNotEmpty, reason: '${entry.key}: $k');
          final metadata = template['@$k'] as Map<String, dynamic>?;
          final args = metadata?['placeholders'] as Map<String, dynamic>? ?? {};
          for (final arg in args.keys) {
            expect(
              text.contains('{$arg}') || text.contains('{$arg,'),
              isTrue,
              reason: '${entry.key}: $k ($arg)',
            );
          }
          if (entry.key != 'ru') {
            expect(text, isNot(matches(RegExp('[А-Яа-яЁё]'))), reason: k);
          }
          if (k == 'premiumBadgeShort') {
            expect(text, 'PRO');
            continue;
          }
          if (entry.key == 'he' &&
              !const {
                'B',
                'C',
                '30',
                '40',
                'Google Play',
                'SBP',
              }.contains(text)) {
            expect(text, matches(RegExp('[א-ת]')), reason: k);
          }
        }
      }
    },
  );

  test('System language and feed labels follow the selected locale', () {
    for (final code in ['he', 'iw', 'en', 'ru', 'fr']) {
      final lang = AppSettings.detectSystemLanguage(Locale(code));
      expect(lang, {'ru': 'ru', 'en': 'en'}[code] ?? 'he');
      final strings = lookupAppLocalizations(Locale(lang));
      expect(
        strings.feedQuestionBadge(3, 7),
        {
          'he': 'שאלון 3 · שאלה 7',
          'ru': 'Билет 3 · Вопрос 7',
          'en': 'Set 3 · Question 7',
        }[lang],
      );
    }
  });
}
