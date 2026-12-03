import 'package:flutter/material.dart';

import '../l10n/gen/serbia_strings.dart';
import '../ui/theme.dart';
import 'engine.dart';

class SerbiaGameHud extends StatelessWidget {
  const SerbiaGameHud({
    super.key,
    required this.score,
    required this.seconds,
    required this.onExit,
    this.totalSeconds = SerbiaGameScore.roundSeconds,
  });

  final SerbiaGameScore score;
  final int seconds;
  final int totalSeconds;
  final VoidCallback onExit;

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    final time =
        '${seconds ~/ 60}:${(seconds % 60).toString().padLeft(2, '0')}';
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        IconButton.filledTonal(
          tooltip: strings.close,
          icon: const Icon(Icons.close_rounded),
          onPressed: onExit,
        ),
        const SizedBox(width: 8),
        Expanded(
          child: Panel(
            radius: 14,
            padding: const EdgeInsets.fromLTRB(12, 9, 12, 7),
            child: Column(
              children: [
                Wrap(
                  spacing: 12,
                  runSpacing: 4,
                  alignment: WrapAlignment.spaceBetween,
                  children: [
                    _HudNumber(
                      label: strings.score,
                      icon: Icons.emoji_events_rounded,
                      value: '${score.score}',
                      color: context.colors.gold,
                    ),
                    _HudNumber(
                      label: strings.gameTime,
                      icon: Icons.timer_outlined,
                      value: time,
                      color: seconds <= 5
                          ? context.scheme.error
                          : context.scheme.primary,
                    ),
                    _HudNumber(
                      label: strings.gameLives,
                      icon: Icons.favorite_rounded,
                      value: '${score.lives}',
                      color: context.scheme.error,
                    ),
                  ],
                ),
                const SizedBox(height: 8),
                ExcludeSemantics(
                  child: LinearProgressIndicator(
                    value: seconds / totalSeconds,
                    minHeight: 3,
                    borderRadius: BorderRadius.circular(4),
                  ),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HudNumber extends StatelessWidget {
  const _HudNumber({
    required this.label,
    required this.value,
    required this.icon,
    required this.color,
  });

  final String label;
  final String value;
  final IconData icon;
  final Color color;

  @override
  Widget build(BuildContext context) => Semantics(
    label: label,
    value: value,
    excludeSemantics: true,
    child: Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Icon(icon, size: 17, color: color),
        const SizedBox(width: 4),
        Text(
          value,
          style: const TextStyle(
            fontWeight: FontWeight.w800,
            fontFeatures: [FontFeature.tabularFigures()],
          ),
        ),
      ],
    ),
  );
}
