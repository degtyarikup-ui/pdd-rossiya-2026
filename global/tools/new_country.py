#!/usr/bin/env python3
"""Scaffold a new isolated country app shell inside pdd-global/apps/<slug>."""

import argparse
import json
import shutil
from pathlib import Path

ROOT = Path(__file__).resolve().parent.parent


def main():
    parser = argparse.ArgumentParser(description="Create a thin country app shell in pdd-global/apps/<slug>.")
    parser.add_argument("--slug", required=True, help="Directory slug, e.g. new_zealand, taiwan, korea")
    parser.add_argument("--code", required=True, help="ISO 2-letter code, e.g. nz, tw, kr")
    parser.add_argument("--flag", required=True, help="Flag emoji, e.g. 🇳🇿")
    parser.add_argument("--title", required=True, help="App title, e.g. 'NZ Road Code Prep'")
    parser.add_argument("--bundle-id", required=True, help="Store ID, e.g. online.pdddrive.nz")
    parser.add_argument("--questions", type=int, default=30, help="Exam question count")
    parser.add_argument("--minutes", type=int, default=30, help="Exam time limit in minutes")
    parser.add_argument("--max-mistakes", type=int, default=3, help="Max allowed mistakes")
    parser.add_argument("--rhd", action="store_true", help="Right-hand drive (left-side traffic)")
    parser.add_argument("--source-name", required=True, help="Official authority name")
    parser.add_argument("--source-url", required=True, help="Official HTTPS source URL")
    parser.add_argument("--lang", default="en", help="Default language code (e.g. en)")
    parser.add_argument("--dry-run", action="store_true", help="Preview files without writing")
    args = parser.parse_args()

    slug = args.slug.lower().strip()
    pkg_name = f"pdd_{slug}"
    app_dir = ROOT / "apps" / slug
    if app_dir.exists() and not args.dry_run:
        raise SystemExit(f"Directory already exists: {app_dir}")

    files = {
        "pubspec.yaml": f"""name: {pkg_name}
description: Independent {args.title} driving theory app.
publish_to: none
resolution: workspace
version: 0.1.0+1

environment:
  sdk: ^3.11.4

dependencies:
  flutter:
    sdk: flutter
  pdd_core:
    path: ../../packages/pdd_core
  pdd_design:
    path: ../../packages/pdd_design
  pdd_exam_ui:
    path: ../../packages/pdd_exam_ui

dev_dependencies:
  flutter_test:
    sdk: flutter
  flutter_lints: ^6.0.0

flutter:
  uses-material-design: true
  assets:
    - assets/content/
  fonts:
    - family: Onest
      fonts:
        - asset: assets/fonts/Onest-Regular.ttf
        - asset: assets/fonts/Onest-Medium.ttf
          weight: 500
        - asset: assets/fonts/Onest-SemiBold.ttf
          weight: 600
        - asset: assets/fonts/Onest-Bold.ttf
          weight: 700
        - asset: assets/fonts/Onest-ExtraBold.ttf
          weight: 800
""",
        "AGENTS.md": f"""# apps/{slug} — {args.title}

Тонкая страновая оболочка. Общий UI и движок — в `../../packages/`.

- Bundle ID: `{args.bundle_id}`
- Экзамен: {args.questions} вопросов, {args.minutes} мин, макс. {args.max_mistakes} ошибок.
- Официальный источник: {args.source_name} ({args.source_url}).
""",
        "lib/main.dart": f"""import 'package:flutter/material.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';

import '{slug}_config.dart';

void main() {{
  runApp(PddAppShell(config: countryConfig));
}}
""",
        f"lib/{slug}_config.dart": f"""import 'package:pdd_core/pdd_core.dart';

final CountryConfig countryConfig = CountryConfig(
  countryCode: '{args.code.lower()}',
  flagEmoji: '{args.flag}',
  bundleId: '{args.bundle_id}',
  isRightHandDrive: {'true' if args.rhd else 'false'},
  examRules: const ExamRules(
    questionCount: {args.questions},
    duration: Duration(minutes: {args.minutes}),
    maxMistakes: {args.max_mistakes},
  ),
  officialSourceName: '{args.source_name}',
  officialSourceUrl: '{args.source_url}',
  defaultLanguageCode: '{args.lang}',
  languages: const [
    LanguageOption(code: '{args.lang}', nativeName: '{args.lang.upper()}'),
  ],
  bankAssetPath: 'assets/content/sample_bank.json',
  stringsByLanguage: const {{
    '{args.lang}': PddUiStrings(
      appTitle: '{args.title}',
      examTitle: 'Mock Exam',
      examSubtitle: '{args.questions} questions · {args.minutes} min · max {args.max_mistakes} mistakes',
      practiceTitle: 'Practice',
      practiceSubtitle: 'All questions with explanations',
      topicsTitle: 'Topics',
      topicsSubtitle: 'Study by topic',
      languageLabel: 'Language',
      sourceLabel: 'Official source',
      disclaimerText:
          'Independent educational app. Not affiliated with or endorsed by {args.source_name} and does not represent a government entity.',
      questionCounter: 'Question',
      submitMulti: 'Submit',
      nextQuestion: 'Next',
      finishExam: 'Finish',
      passedTitle: 'Passed',
      failedTitle: 'Failed',
      expiredTitle: 'Time Expired',
      mistakesLabel: 'Mistakes',
      correctLabel: 'Correct',
      backHome: 'Back Home',
      leaveTitle: 'Leave exam?',
      leaveBody: 'Current progress will be lost.',
      stayLabel: 'Stay',
      leaveLabel: 'Leave',
      explanationLabel: 'Explanation',
      emptyBankMessage: 'Question bank not loaded yet.',
    ),
  }},
);
""",
        "assets/content/sample_bank.json": json.dumps(
            {
                "countryCode": args.code.lower(),
                "version": "0.1.0-sample",
                "sourceName": args.source_name,
                "questions": [],
            },
            ensure_ascii=False,
            indent=2,
        )
        + "\n",
        f"test/{slug}_smoke_test.dart": f"""import 'package:flutter_test/flutter_test.dart';
import 'package:pdd_exam_ui/pdd_exam_ui.dart';
import 'package:{pkg_name}/{slug}_config.dart';

void main() {{
  testWidgets('{args.title} boots with disclaimer and source URL', (tester) async {{
    await tester.pumpWidget(PddAppShell(config: countryConfig));
    await tester.pumpAndSettle();
    expect(find.textContaining('{args.source_url}'), findsOneWidget);
  }});
}}
""",
    }

    if args.dry_run:
        print(f"[DRY RUN] Would create {app_dir} with {len(files)} files:")
        for rel in files:
            print(f"  - apps/{slug}/{rel}")
        print(f"  + register 'apps/{slug}' in root pubspec.yaml")
        return

    for rel, content in files.items():
        target = app_dir / rel
        target.parent.mkdir(parents=True, exist_ok=True)
        target.write_text(content, encoding="utf-8")

    # Copy shared Onest fonts from apps/israel if available
    src_fonts = ROOT / "apps/israel/assets/fonts"
    if src_fonts.exists():
        shutil.copytree(src_fonts, app_dir / "assets/fonts")

    # Register in root pubspec.yaml
    root_pubspec = ROOT / "pubspec.yaml"
    text = root_pubspec.read_text(encoding="utf-8")
    entry = f"  - apps/{slug}\n"
    if entry not in text:
        text = text.replace("workspace:\n", f"workspace:\n{entry}", 1)
        root_pubspec.write_text(text, encoding="utf-8")

    print(f"Created apps/{slug}. Next steps:")
    print(f"  1. flutter pub get")
    print(f"  2. dart run tools/check_boundaries.dart")
    print(f"  3. (cd apps/{slug} && flutter create --platforms=ios,android --org online.pdddrive --project-name {pkg_name} .)")


if __name__ == "__main__":
    main()
