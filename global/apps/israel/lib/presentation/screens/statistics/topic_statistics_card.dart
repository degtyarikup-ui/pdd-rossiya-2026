import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/services/usage_reporter.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/training/training_screen.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

import 'statistics_style.dart';
import 'study_statistics.dart';

class TopicStatisticsCard extends StatefulWidget {
  const TopicStatisticsCard({super.key, required this.topics});

  final List<TopicStats> topics;

  @override
  State<TopicStatisticsCard> createState() => _TopicStatisticsCardState();
}

class _TopicStatisticsCardState extends State<TopicStatisticsCard> {
  static const _previewCount = 5;
  bool _expanded = false;

  void _toggle() {
    HapticFeedbackHelper.tap();
    setState(() => _expanded = !_expanded);
    // Keep the beginning of the list in view after the button moves.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      AppScrollFade.reveal(
        context,
        duration: const Duration(milliseconds: 230),
        curve: Curves.easeOut,
      );
    });
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final topics = widget.topics;
    final showToggle = topics.length > _previewCount;
    return LayoutBuilder(
      builder: (context, constraints) {
        final pad = statisticsPadding(constraints.maxWidth);
        return Material(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          clipBehavior: Clip.antiAlias,
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Padding(
                padding: EdgeInsets.fromLTRB(pad, _expanded ? 4 : pad, pad, 4),
                child: Wrap(
                  spacing: AppDimensions.spacingS,
                  alignment: WrapAlignment.spaceBetween,
                  crossAxisAlignment: WrapCrossAlignment.center,
                  children: [
                    Text(
                      appL10n.topics,
                      style: statisticsHeading.copyWith(
                        color: colors.primaryText,
                      ),
                    ),
                    if (_expanded)
                      _TopicToggle(
                        label: appL10n.hideExtraWeakTopics,
                        expanded: true,
                        onTap: _toggle,
                      )
                    else
                      Padding(
                        padding: const EdgeInsetsDirectional.only(end: 22),
                        child: Text(
                          appL10n.statisticsAnswers,
                          style: TextStyle(
                            fontSize: 13,
                            fontWeight: FontWeight.w500,
                            color: colors.statisticsMuted,
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              for (final topic
                  in _expanded ? topics : topics.take(_previewCount))
                _TopicRow(
                  key: ValueKey(topic.index),
                  topic: topic,
                  padding: pad,
                ),
              if (showToggle) ...[
                Divider(
                  height: 8,
                  thickness: 1,
                  indent: pad,
                  endIndent: pad,
                  color: colors.divider,
                ),
                _TopicToggle(
                  label: _expanded
                      ? appL10n.hideExtraWeakTopics
                      : appL10n.statisticsAllTopics(topics.length),
                  expanded: _expanded,
                  onTap: _toggle,
                ),
              ] else
                const SizedBox(height: AppDimensions.spacingS),
            ],
          ),
        );
      },
    );
  }
}

class _TopicRow extends StatelessWidget {
  const _TopicRow({super.key, required this.topic, required this.padding});
  final TopicStats topic;
  final double padding;

  void _open(BuildContext context) {
    HapticFeedbackHelper.tap();
    final questions = topic.questions
        .map((question) => question.toMap())
        .toList();
    Navigator.push(
      context,
      MaterialPageRoute<void>(
        builder: (_) => TrainingScreen(
          questions: questions,
          title: topic.name,
          usageFeature: UsageFeature.topics,
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final total = topic.questions.length;
    final label = Text(
      topic.name,
      style: TextStyle(
        fontWeight: FontWeight.w500,
        color: colors.primaryText,
        fontSize: 14,
        height: 1.32,
      ),
    );
    final count = Text.rich(
      TextSpan(
        text: '${topic.answered}',
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: colors.primaryText,
        ),
        children: [
          TextSpan(
            text: ' / $total',
            style: TextStyle(
              fontWeight: FontWeight.w500,
              color: colors.statisticsMuted,
            ),
          ),
        ],
      ),
      textDirection: TextDirection.ltr,
    );
    return Semantics(
      button: true,
      label:
          '${topic.name}, ${appL10n.statisticsAnswers} ${appL10n.valueOfTotal(topic.answered, total)}',
      excludeSemantics: true,
      onTap: () => _open(context),
      child: InkWell(
        onTap: () => _open(context),
        child: Padding(
          padding: EdgeInsetsDirectional.fromSTEB(padding, 12, padding - 4, 13),
          child: Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    LayoutBuilder(
                      builder: (context, constraints) {
                        if (MediaQuery.textScalerOf(context).scale(14) * 13 >
                            constraints.maxWidth) {
                          return Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [label, const SizedBox(height: 4), count],
                          );
                        }
                        return Row(
                          crossAxisAlignment: CrossAxisAlignment.baseline,
                          textBaseline: TextBaseline.alphabetic,
                          children: [
                            Expanded(child: label),
                            const SizedBox(width: 10),
                            count,
                          ],
                        );
                      },
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    LinearProgressIndicator(
                      value: topic.fraction,
                      minHeight: 5,
                      color: topic.answered == total
                          ? colors.greenStroke
                          : colors.accent,
                      backgroundColor: colors.statisticsTrack,
                      borderRadius: BorderRadius.circular(5),
                      trackGap: 0,
                      stopIndicatorRadius: 0,
                    ),
                  ],
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                Icons.chevron_right_rounded,
                color: colors.secondaryText,
                size: 20,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TopicToggle extends StatelessWidget {
  const _TopicToggle({
    required this.label,
    required this.expanded,
    required this.onTap,
  });
  final String label;
  final bool expanded;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = AppColors.of(context).statisticsPlot;
    return Semantics(
      button: true,
      expanded: expanded,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(AppDimensions.buttonRadius),
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Flexible(
                child: Text(
                  label,
                  style: TextStyle(
                    color: color,
                    fontSize: 14,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
              const SizedBox(width: 4),
              Icon(
                expanded
                    ? Icons.keyboard_arrow_up_rounded
                    : Icons.keyboard_arrow_down_rounded,
                size: 20,
                color: color,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
