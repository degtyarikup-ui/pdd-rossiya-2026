import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_heading.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/study_topic_art.dart';

/// Экран 2 онбординга: наглядный прогресс по темам и практика без воды.
class OnboardingSmartPracticeStep extends StatefulWidget {
  const OnboardingSmartPracticeStep({super.key});

  @override
  State<OnboardingSmartPracticeStep> createState() =>
      _OnboardingSmartPracticeStepState();
}

class _OnboardingSmartPracticeStepState
    extends State<OnboardingSmartPracticeStep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _controller = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 760),
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _controller.value = 1;
    } else if (!_started) {
      _started = true;
      _controller.forward();
    }
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final l10n = context.l10n;
    final config = CountryConfig.current;
    return LayoutBuilder(
      builder: (context, constraints) {
        final availableHeight = constraints.maxHeight;
        final compact = availableHeight < 530;
        final topPad = compact ? 4.0 : 12.0;
        final headerToCardsGap = compact ? 12.0 : 26.0;
        final cardGap = compact ? 8.0 : 14.0;
        final pad = ((availableHeight - 440) / 10).clamp(7.0, 24.0);
        final thumbSize = (availableHeight * .095).clamp(38.0, 68.0);
        final ringSize = (availableHeight * .082).clamp(40.0, 58.0);
        final topics = [
          ('traffic_laws', 20, colors.greenStroke),
          ('safety', 17, colors.accent),
          ('vehicle', 12, colors.goldStroke),
          ('signs', 7, colors.red),
        ];

        return SingleChildScrollView(
          key: const ValueKey('onboarding-step-1-scroll'),
          child: Align(
            alignment: Alignment.topCenter,
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  AppDimensions.screenPadding,
                  topPad,
                  AppDimensions.screenPadding,
                  8,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    OnboardingHeading(
                      title: l10n.onboardingSmartTitle,
                      subtitle: l10n.onboardingSmartSubtitle(
                        config.topicsCount,
                      ),
                      compact: compact,
                    ),
                    SizedBox(height: headerToCardsGap),
                    Text(
                      l10n.onboardingProgressExample,
                      style: TextStyle(
                        fontSize: 14,
                        fontWeight: FontWeight.w600,
                        color: colors.secondaryText,
                      ),
                    ),
                    const SizedBox(height: AppDimensions.spacingS),
                    for (final (index, topic) in topics.indexed) ...[
                      if (index > 0) SizedBox(height: cardGap),
                      _StaggeredSlide(
                        animation: _controller,
                        begin: .12 * index,
                        end: .52 + .14 * index,
                        child: _TopicProgressPreviewCard(
                          topicId: topic.$1,
                          title: studyTopicTitle(l10n, topic.$1)!,
                          subtitle: l10n.onboardingTopicScore(topic.$2, 20),
                          progress: topic.$2 / 20,
                          progressAnimation: _controller,
                          ringColor: topic.$3,
                          verticalPadding: pad,
                          thumbSize: thumbSize,
                          ringSize: ringSize,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ).withScrollFade();
      },
    );
  }
}

class _StaggeredSlide extends StatelessWidget {
  const _StaggeredSlide({
    required this.animation,
    required this.begin,
    required this.end,
    required this.child,
  });

  final Animation<double> animation;
  final double begin;
  final double end;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return AnimatedBuilder(
      animation: animation,
      builder: (context, _) {
        final raw = ((animation.value - begin) / (end - begin)).clamp(0.0, 1.0);
        final t = Curves.easeOutCubic.transform(raw);
        return Opacity(
          opacity: t,
          child: Transform.translate(
            offset: Offset(0, 14 * (1 - t)),
            child: child,
          ),
        );
      },
    );
  }
}

class _TopicProgressPreviewCard extends StatelessWidget {
  const _TopicProgressPreviewCard({
    required this.topicId,
    required this.title,
    required this.subtitle,
    required this.progress,
    required this.progressAnimation,
    required this.ringColor,
    required this.verticalPadding,
    required this.thumbSize,
    required this.ringSize,
  });

  final String topicId;
  final String title;
  final String subtitle;
  final double progress;
  final Animation<double> progressAnimation;
  final Color ringColor;
  final double verticalPadding;
  final double thumbSize;
  final double ringSize;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final largeText = MediaQuery.textScalerOf(context).scale(16) > 20;
    final percentText = '${(progress * 100).round()}%';

    return Semantics(
      label: '$title, $subtitle, $percentText',
      excludeSemantics: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.cardBackground,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: colors.divider, width: 1),
        ),
        child: Padding(
          padding: EdgeInsets.symmetric(
            horizontal: thumbSize < 48 ? 12 : 16,
            vertical: verticalPadding,
          ),
          child: Row(
            children: [
              if (!largeText) ...[
                StudyTopicArt(topicId: topicId, size: thumbSize),
                SizedBox(width: thumbSize < 48 ? 10 : 16),
              ],
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: TextStyle(
                        fontSize: thumbSize < 48 ? 14 : 16.5,
                        fontWeight: FontWeight.w700,
                        height: 1.22,
                        color: colors.primaryText,
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: thumbSize < 48 ? 12 : 14,
                        fontWeight: FontWeight.w500,
                        height: 1.25,
                        color: colors.secondaryText,
                        fontFeatures: const [FontFeature.tabularFigures()],
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(width: AppDimensions.spacingM),
              AnimatedBuilder(
                animation: progressAnimation,
                builder: (context, _) {
                  final eased = Curves.easeOutCubic.transform(
                    progressAnimation.value,
                  );
                  return SizedBox(
                    width: ringSize,
                    height: ringSize,
                    child: CustomPaint(
                      painter: _ProgressRingPainter(
                        progress: progress * eased,
                        activeColor: ringColor,
                        trackColor: colors.gray,
                      ),
                      child: Center(
                        child: Padding(
                          padding: const EdgeInsets.all(6),
                          child: FittedBox(
                            fit: BoxFit.scaleDown,
                            child: Text(
                              percentText,
                              textDirection: TextDirection.ltr,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: FontWeight.w700,
                                color: colors.primaryText,
                                fontFeatures: const [
                                  FontFeature.tabularFigures(),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  );
                },
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ProgressRingPainter extends CustomPainter {
  const _ProgressRingPainter({
    required this.progress,
    required this.activeColor,
    required this.trackColor,
  });

  final double progress;
  final Color activeColor;
  final Color trackColor;

  @override
  void paint(Canvas canvas, Size size) {
    const strokeWidth = 4.5;
    final center = Offset(size.width / 2, size.height / 2);
    final radius = (math.min(size.width, size.height) - strokeWidth) / 2;

    final trackPaint = Paint()
      ..color = trackColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth;
    canvas.drawCircle(center, radius, trackPaint);

    final clamped = progress.clamp(0.0, 1.0);
    if (clamped <= 0) return;

    final activePaint = Paint()
      ..color = activeColor
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.round;
    canvas.drawArc(
      Rect.fromCircle(center: center, radius: radius),
      -math.pi / 2,
      2 * math.pi * clamped,
      false,
      activePaint,
    );
  }

  @override
  bool shouldRepaint(covariant _ProgressRingPainter oldDelegate) =>
      oldDelegate.progress != progress ||
      oldDelegate.activeColor != activeColor ||
      oldDelegate.trackColor != trackColor;
}
