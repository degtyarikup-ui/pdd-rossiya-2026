import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart' show ScrollCacheExtent;
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_heading.dart';
import 'package:pdd_israel/presentation/widgets/exam_facts.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

class OnboardingLearnersStep extends StatefulWidget {
  const OnboardingLearnersStep({super.key});

  @override
  State<OnboardingLearnersStep> createState() => _OnboardingLearnersStepState();
}

class _OnboardingLearnersStepState extends State<OnboardingLearnersStep>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 780),
  );
  late final Animation<double> _curve = CurvedAnimation(
    parent: _entrance,
    curve: Curves.easeOutCubic,
  );
  bool _started = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _started = true;
      _entrance.value = 1;
    } else if (!_started) {
      _started = true;
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final rows = CountryConfig.onboardingLearnerRows;
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final compact = height < 530 || scale > 1.25;
        final gap = (height * .035).clamp(12.0, 28.0);
        final reserved = (compact ? 210 : 272) * scale.clamp(1.0, 1.5);
        final cardHeight = ((height - reserved) / 2).clamp(92.0, 255.0);
        final cardWidth = (cardHeight * .78).roundToDouble();
        Widget inset(Widget child) => Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: Padding(
              padding: const EdgeInsets.symmetric(
                horizontal: AppDimensions.screenPadding,
              ),
              child: child,
            ),
          ),
        );

        return SingleChildScrollView(
          key: const ValueKey('onboarding-step-0-scroll'),
          child: ConstrainedBox(
            constraints: BoxConstraints(minHeight: height),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.spaceEvenly,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                inset(
                  OnboardingHeading(
                    title: l10n.onboardingHeroTitle,
                    subtitle: l10n.onboardingHeroSubtitle,
                    compact: compact,
                  ),
                ),
                Padding(
                  padding: EdgeInsets.symmetric(vertical: gap),
                  child: ExcludeSemantics(
                    child: FadeTransition(
                      opacity: _curve.drive(Tween(begin: .35, end: 1.0)),
                      child: Column(
                        children: [
                          for (var i = 0; i < rows.length; i++) ...[
                            if (i > 0) SizedBox(height: compact ? 8 : 12),
                            AnimatedBuilder(
                              animation: _curve,
                              builder: (context, child) => Transform.translate(
                                offset: Offset(
                                  (i.isEven != rtl ? 22 : -22) *
                                      (1 - _curve.value),
                                  0,
                                ),
                                child: child,
                              ),
                              child: _PhotoStrip(
                                photos: rows[i],
                                cardWidth: cardWidth,
                                cardHeight: cardHeight,
                                leadingInset: AppDimensions.screenPadding,
                                initialOffset: i.isEven
                                    ? 0
                                    : (cardWidth * .56).roundToDouble(),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
                inset(ExamFacts(compact: compact)),
              ],
            ),
          ),
        ).withScrollFade();
      },
    );
  }
}

class _PhotoStrip extends StatefulWidget {
  const _PhotoStrip({
    required this.photos,
    required this.cardWidth,
    required this.cardHeight,
    required this.leadingInset,
    required this.initialOffset,
  });

  final List<String> photos;
  final double cardWidth;
  final double cardHeight;
  final double leadingInset;
  final double initialOffset;

  @override
  State<_PhotoStrip> createState() => _PhotoStripState();
}

class _PhotoStripState extends State<_PhotoStrip> {
  late final ScrollController _scrollController = ScrollController(
    initialScrollOffset: widget.initialOffset,
  );

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final cacheWidth =
        (widget.cardWidth * MediaQuery.devicePixelRatioOf(context))
            .ceil()
            .clamp(1, 480);

    return SizedBox(
      height: widget.cardHeight,
      child: ListView.separated(
        controller: _scrollController,
        scrollCacheExtent: ScrollCacheExtent.pixels(widget.cardWidth + 14),
        scrollDirection: Axis.horizontal,
        physics: const BouncingScrollPhysics(),
        padding: EdgeInsetsDirectional.only(
          start: widget.leadingInset,
          end: AppDimensions.screenPadding,
        ),
        itemCount: widget.photos.length,
        separatorBuilder: (_, _) =>
            SizedBox(width: widget.cardHeight < 140 ? 8 : 12),
        itemBuilder: (context, index) {
          final asset = widget.photos[index];
          return ClipRRect(
            borderRadius: BorderRadius.circular(
              widget.cardHeight < 140 ? 14 : 20,
            ),
            child: Container(
              width: widget.cardWidth,
              height: widget.cardHeight,
              color: colors.gray,
              child: Image.asset(
                asset,
                cacheWidth: cacheWidth,
                width: widget.cardWidth,
                height: widget.cardHeight,
                fit: BoxFit.cover,
                alignment: const Alignment(0, -0.2),
                errorBuilder: (_, _, _) => Center(
                  child: Icon(
                    Icons.badge_outlined,
                    color: colors.secondaryText,
                    size: 28,
                  ),
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}
