import 'package:flutter/material.dart';

import 'app_colors.dart';
import 'app_dimensions.dart';

enum AnswerVisualState { idle, selected, correct, wrong }

class PddModeTile extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final VoidCallback onTap;
  final bool primary;

  const PddModeTile({
    super.key,
    required this.icon,
    required this.title,
    required this.subtitle,
    required this.onTap,
    this.primary = false,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final bg = primary ? c.accent : c.cardBackground;
    final fg = primary ? c.white : c.primaryText;
    final sub = primary ? c.white.withValues(alpha: 0.85) : c.secondaryText;

    return Material(
      color: bg,
      borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Padding(
          padding: const EdgeInsets.all(AppDimensions.spacingL),
          child: Row(
            children: [
              Container(
                width: 44,
                height: 44,
                decoration: BoxDecoration(
                  color: primary
                      ? c.white.withValues(alpha: 0.18)
                      : c.lightAccent,
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: primary ? c.white : c.accent),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w700,
                        color: fg,
                      ),
                    ),
                    const SizedBox(height: 2),
                    Text(
                      subtitle,
                      style: TextStyle(fontSize: 13, color: sub),
                    ),
                  ],
                ),
              ),
              Icon(Icons.chevron_right_rounded, color: sub),
            ],
          ),
        ),
      ),
    );
  }
}

class PddAnswerTile extends StatelessWidget {
  final int index;
  final String text;
  final AnswerVisualState state;
  final VoidCallback? onTap;

  const PddAnswerTile({
    super.key,
    required this.index,
    required this.text,
    required this.state,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final (bg, border, badgeBg, badgeFg) = switch (state) {
      AnswerVisualState.idle => (
        c.cardBackground,
        c.divider,
        c.gray,
        c.primaryText,
      ),
      AnswerVisualState.selected => (
        c.lightAccent,
        c.accent,
        c.accent,
        c.white,
      ),
      AnswerVisualState.correct => (
        c.greenLight,
        c.green,
        c.green,
        c.white,
      ),
      AnswerVisualState.wrong => (
        c.redLight,
        c.red,
        c.red,
        c.white,
      ),
    };

    return Material(
      color: bg,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        side: BorderSide(color: border, width: state == AnswerVisualState.idle ? 1 : 1.5),
      ),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            minHeight: AppDimensions.answerOptionMinHeight,
          ),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
            child: Row(
              children: [
                Container(
                  width: 28,
                  height: 28,
                  alignment: Alignment.center,
                  decoration: BoxDecoration(
                    color: badgeBg,
                    borderRadius: BorderRadius.circular(8),
                  ),
                  child: Text(
                    '${index + 1}',
                    style: TextStyle(
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: badgeFg,
                    ),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Text(
                    text,
                    style: TextStyle(
                      fontSize: 15,
                      height: 1.3,
                      color: c.primaryText,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Mandatory store-compliance card (Google Play Government Apps & Apple 2.3/5.1).
class PddDisclaimerCard extends StatelessWidget {
  final String disclaimerText;
  final String sourceLabel;
  final String sourceUrl;

  const PddDisclaimerCard({
    super.key,
    required this.disclaimerText,
    required this.sourceLabel,
    required this.sourceUrl,
  });

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: c.gray,
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            disclaimerText,
            style: TextStyle(fontSize: 12, height: 1.35, color: c.secondaryText),
          ),
          const SizedBox(height: 6),
          Text(
            '$sourceLabel: $sourceUrl',
            style: TextStyle(
              fontSize: 11.5,
              fontWeight: FontWeight.w600,
              color: c.accent,
            ),
          ),
        ],
      ),
    );
  }
}
