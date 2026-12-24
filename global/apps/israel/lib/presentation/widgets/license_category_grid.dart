import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/utils/haptic_feedback.dart';
import 'package:pdd_israel/data/models/ticket_category.dart';
import 'package:pdd_israel/l10n/l10n.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';

String licenseCategoryName(BuildContext context, TicketCategory category) {
  final l10n = context.l10n;
  return switch (category) {
    TicketCategory.b => l10n.licenseCar,
    TicketCategory.a => l10n.licenseMotorcycle,
    TicketCategory.c1 => l10n.licenseTruck,
    TicketCategory.c => l10n.licenseHeavyTruck,
    TicketCategory.d => l10n.licenseBus,
    TicketCategory.tractor => l10n.licenseTractor,
  };
}

class LicenseVehicleArt extends StatelessWidget {
  const LicenseVehicleArt({
    super.key,
    required this.category,
    required this.height,
  });

  final TicketCategory category;
  final double height;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/license_${category.name}.webp',
    height: height,
    fit: BoxFit.contain,
    excludeFromSemantics: true,
  );
}

/// The same six choices at setup and in settings. Flow into fewer columns
/// when labels need more room, keeping the entire tile tappable.
class LicenseCategoryGrid extends StatelessWidget {
  const LicenseCategoryGrid({
    super.key,
    required this.selected,
    required this.onSelected,
    this.compact = false,
  });

  final TicketCategory selected;
  final ValueChanged<TicketCategory> onSelected;
  final bool compact;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final unit = MediaQuery.textScalerOf(context).scale(13) / 13;
      final width = constraints.maxWidth / unit;
      final columns = width >= 276
          ? 3
          : width >= 190
          ? 2
          : 1;
      final gap = compact || constraints.maxWidth < 320 ? 8.0 : 10.0;
      final artSize = compact
          ? 52.0
          : (constraints.maxWidth * .20).clamp(60.0, 90.0);
      return Column(
        children: [
          for (int i = 0; i < TicketCategory.values.length; i += columns) ...[
            if (i != 0) SizedBox(height: gap),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (final c
                      in TicketCategory.values.skip(i).take(columns)) ...[
                    if (c.index != i) SizedBox(width: gap),
                    Expanded(
                      child: _CategoryTile(
                        key: ValueKey('license-category-${c.name}'),
                        category: c,
                        selected: c == selected,
                        artSize: artSize,
                        horizontal: columns == 1,
                        onTap: () {
                          HapticFeedbackHelper.select();
                          onSelected(c);
                        },
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ],
        ],
      );
    },
  );
}

class _CategoryTile extends StatelessWidget {
  const _CategoryTile({
    super.key,
    required this.category,
    required this.selected,
    required this.artSize,
    required this.horizontal,
    required this.onTap,
  });

  final TicketCategory category;
  final bool selected;
  final double artSize;
  final bool horizontal;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final colors = context.colors;
    final compact = artSize < 60;
    final title = licenseCategoryName(context, category);
    final radius = BorderRadius.circular(AppDimensions.cardRadius);
    final code = Text(
      category.label,
      textDirection: TextDirection.ltr,
      style: TextStyle(
        color: colors.primaryText,
        fontSize: compact ? 16 : 18,
        height: 1.1,
        fontWeight: FontWeight.w800,
      ),
    );
    final name = Text(
      title,
      textAlign: horizontal ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: compact ? 12 : 13,
        height: 1.15,
        fontWeight: FontWeight.w600,
        color: colors.primaryText,
      ),
    );
    final check = Icon(
      Icons.check_circle_rounded,
      size: 19,
      color: colors.accent,
    );
    final art = LicenseVehicleArt(category: category, height: artSize);
    return Semantics(
      button: true,
      selected: selected,
      inMutuallyExclusiveGroup: true,
      label: '${category.label}, $title',
      child: AppPressFeedback(
        pressedScale: .97,
        child: Material(
          animationDuration: MediaQuery.disableAnimationsOf(context)
              ? Duration.zero
              : const Duration(milliseconds: 180),
          color: selected ? colors.lightAccent : colors.cardBackground,
          shape: RoundedRectangleBorder(
            borderRadius: radius,
            side: BorderSide(
              color: selected ? colors.accent : colors.divider,
              width: selected ? 2 : 1,
            ),
          ),
          child: InkWell(
            borderRadius: radius,
            onTap: onTap,
            child: ExcludeSemantics(
              child: Padding(
                padding: EdgeInsets.symmetric(
                  vertical: compact ? 7 : 10,
                  horizontal: 6,
                ),
                child: horizontal
                    ? Row(
                        children: [
                          art,
                          const SizedBox(width: 10),
                          Expanded(
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [code, const SizedBox(height: 4), name],
                            ),
                          ),
                          const SizedBox(width: 6),
                          if (selected) check else const SizedBox(width: 19),
                        ],
                      )
                    : Column(
                        children: [
                          Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 5),
                            child: Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [code, if (selected) check],
                            ),
                          ),
                          art,
                          Expanded(child: Center(child: name)),
                        ],
                      ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
