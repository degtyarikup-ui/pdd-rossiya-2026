import 'package:flutter/material.dart';
import 'package:pdd_israel/core/config/country_config.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/data/services/onboarding_service.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/screens/onboarding/widgets/onboarding_heading.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_israel/presentation/widgets/license_category_grid.dart';

class OnboardingPersonalizeStep extends StatelessWidget {
  const OnboardingPersonalizeStep({
    super.key,
    required this.selectedCategory,
    required this.selectedPace,
    required this.onCategoryChanged,
    required this.onPaceChanged,
  });

  final TicketCategory selectedCategory;
  final OnboardingPace selectedPace;
  final ValueChanged<TicketCategory> onCategoryChanged;
  final ValueChanged<OnboardingPace> onPaceChanged;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final showCategories = CountryConfig.current.hasCdCategory;
    return LayoutBuilder(
      builder: (context, constraints) {
        final height = constraints.maxHeight;
        final compact = height < 540;
        final gap = (height * .03).clamp(10.0, 24.0);
        final section = TextStyle(
          fontSize: compact ? 14 : 16,
          height: 1.2,
          fontWeight: FontWeight.w600,
          color: colors.primaryText,
        );
        return SingleChildScrollView(
          key: const ValueKey('onboarding-step-2-scroll'),
          child: Center(
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 600),
              child: Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: AppDimensions.screenPadding,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    SizedBox(height: compact ? 4 : 12),
                    OnboardingHeading(
                      title: showCategories
                          ? l10n.onboardingSetupTitle
                          : l10n.onboardingSetupPaceOnlyTitle,
                      compact: compact,
                    ),
                    if (showCategories) ...[
                      SizedBox(height: gap),
                      Text(l10n.onboardingCategorySection, style: section),
                      SizedBox(height: compact ? 6 : 10),
                      LicenseCategoryGrid(
                        selected: selectedCategory,
                        onSelected: onCategoryChanged,
                        compact: compact,
                      ),
                    ],
                    SizedBox(height: gap),
                    Text(l10n.onboardingPaceSection, style: section),
                    SizedBox(height: compact ? 6 : 10),
                    _PacePicker(
                      selected: selectedPace,
                      onChanged: onPaceChanged,
                      height: height,
                    ),
                    const SizedBox(height: 8),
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

class _PacePicker extends StatelessWidget {
  const _PacePicker({
    required this.selected,
    required this.onChanged,
    required this.height,
  });
  final OnboardingPace selected;
  final ValueChanged<OnboardingPace> onChanged;
  final double height;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final l10n = context.l10n;
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
    final compact = height < 495 && scale <= 1.05;
    final gap = (height * .016).clamp(6.0, 12.0);
    Widget option(OnboardingPace pace) {
      final active = selected == pace;
      final duration = switch (pace) {
        OnboardingPace.calm => l10n.onboardingPaceCalmSub,
        OnboardingPace.optimal => l10n.onboardingPaceOptimalSub,
        OnboardingPace.intensive => l10n.onboardingPaceIntensiveSub,
      };
      final title = Text(
        l10n.onboardingPaceMinutes(pace.minutesPerDay),
        textAlign: compact ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          fontSize: compact ? 13 : 16,
          height: 1.2,
          fontWeight: FontWeight.w700,
          color: colors.primaryText,
        ),
      );
      final forecast = Text(
        duration,
        textAlign: compact ? TextAlign.center : TextAlign.start,
        style: TextStyle(
          fontSize: compact ? 12 : 14,
          height: 1.2,
          fontWeight: FontWeight.w500,
          color: colors.secondaryText,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      );
      final check = Icon(
        active
            ? Icons.check_circle_rounded
            : Icons.radio_button_unchecked_rounded,
        size: compact ? 18 : 21,
        color: active ? colors.accent : colors.secondaryText,
      );
      return Semantics(
        key: ValueKey('onboarding-pace-${pace.minutesPerDay}'),
        button: true,
        selected: active,
        inMutuallyExclusiveGroup: true,
        child: Material(
          animationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          color: active ? colors.lightAccent : colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: active ? colors.accent : colors.divider,
              width: active ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: () {
              HapticFeedbackHelper.select();
              onChanged(pace);
            },
            child: Padding(
              padding: EdgeInsets.symmetric(
                horizontal: compact ? 3 : 16,
                vertical: compact ? 8 : (height * .026).clamp(13.5, 20.0),
              ),
              child: compact
                  ? Column(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        check,
                        const SizedBox(height: 4),
                        title,
                        const SizedBox(height: 4),
                        forecast,
                      ],
                    )
                  : Row(
                      children: [
                        Expanded(
                          child: Wrap(
                            alignment: WrapAlignment.spaceBetween,
                            crossAxisAlignment: WrapCrossAlignment.center,
                            spacing: 6,
                            runSpacing: 4,
                            children: [title, forecast],
                          ),
                        ),
                        const SizedBox(width: 12),
                        check,
                      ],
                    ),
            ),
          ),
        ),
      );
    }

    return compact
        ? IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (final pace in OnboardingPace.values) ...[
                  if (pace.index > 0) SizedBox(width: gap),
                  Expanded(child: option(pace)),
                ],
              ],
            ),
          )
        : Column(
            children: [
              for (final pace in OnboardingPace.values) ...[
                if (pace.index > 0) SizedBox(height: gap),
                option(pace),
              ],
            ],
          );
  }
}
