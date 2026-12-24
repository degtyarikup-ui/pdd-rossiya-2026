import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/l10n/l10n.dart';

String? studyTopicTitle(AppLocalizations l10n, String? topicId) =>
    switch (topicId) {
      'traffic_laws' => l10n.studyTopicTrafficLaws,
      'safety' => l10n.studyTopicSafety,
      'vehicle' => l10n.studyTopicVehicle,
      'signs' => l10n.studyTopicSigns,
      _ => null,
    };

/// Ministry topic IDs stay the same across translations and categories.
class StudyTopicArt extends StatelessWidget {
  const StudyTopicArt({super.key, required this.topicId, required this.size});

  final String? topicId;
  final double size;

  @override
  Widget build(BuildContext context) {
    final asset = switch (topicId) {
      'traffic_laws' ||
      'safety' ||
      'signs' ||
      'vehicle' => 'assets/images/topic_$topicId.webp',
      _ => null,
    };
    return ExcludeSemantics(
      child: SizedBox.square(
        dimension: size,
        child: asset == null
            ? Icon(
                Icons.menu_book_rounded,
                size: size * .75,
                color: context.colors.accent,
              )
            : Image.asset(asset, fit: BoxFit.contain),
      ),
    );
  }
}
