import 'package:pdd_israel/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';
import 'package:pdd_israel/core/constants/app_dimensions.dart';
import 'package:pdd_israel/core/layout/app_content_frame.dart';
import 'package:pdd_israel/presentation/widgets/app_press_feedback.dart';
import 'package:pdd_israel/presentation/widgets/app_scroll_fade.dart';

typedef AppNavigationItem = ({
  IconData icon,
  IconData selectedIcon,
  String label,
});

List<AppNavigationItem> get mainNavigationItems => [
  (
    icon: Icons.menu_book_outlined,
    selectedIcon: Icons.menu_book,
    label: appL10n.training,
  ),
  (
    icon: Icons.style_outlined,
    selectedIcon: Icons.style_rounded,
    label: appL10n.video,
  ),
  (
    icon: Icons.person_outline_rounded,
    selectedIcon: Icons.person_rounded,
    label: appL10n.profile,
  ),
];

/// Web desktop navigation shares destinations and state with the phone bar.
/// The content stays at the same element path when the browser is resized.
class AppNavigationShell extends StatelessWidget {
  const AppNavigationShell({
    super.key,
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
    required this.child,
    this.fullscreen = false,
    this.desktopEnabled = kIsWeb,
    this.desktopFooterBuilder,
    this.backgroundColor,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppNavigationItem> items;
  final Widget child;
  final bool fullscreen;
  final Color? backgroundColor;
  final bool desktopEnabled;
  final Widget Function(bool extended)? desktopFooterBuilder;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return LayoutBuilder(
      builder: (context, constraints) {
        final desktop =
            desktopEnabled &&
            !fullscreen &&
            constraints.maxWidth >= 1100 &&
            constraints.maxHeight >= 500;
        final extended = MediaQuery.textScalerOf(context).scale(14) <= 20;
        return Scaffold(
          // Scaffold reports the measured bar + safe area as bottom padding.
          // Lists paint behind the pill, fixed dashboards reserve that space.
          extendBody: true,
          backgroundColor: backgroundColor ?? colors.homeScreenBackground,
          body: Row(
            crossAxisAlignment: desktop
                ? CrossAxisAlignment.stretch
                : CrossAxisAlignment.center,
            children: [
              if (desktop)
                DecoratedBox(
                  decoration: BoxDecoration(
                    color: colors.cardBackground,
                    border: BorderDirectional(
                      end: BorderSide(color: colors.divider),
                    ),
                  ),
                  child: SafeArea(
                    left: Directionality.of(context) == TextDirection.ltr,
                    right: Directionality.of(context) == TextDirection.rtl,
                    child: NavigationRail(
                      key: const ValueKey('desktop-navigation'),
                      extended: extended,
                      minWidth: 88,
                      minExtendedWidth: 216,
                      backgroundColor: Colors.transparent,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onSelected,
                      groupAlignment: -1,
                      trailing: desktopFooterBuilder == null
                          ? null
                          : Padding(
                              padding: const EdgeInsets.only(
                                top: 24,
                                bottom: 16,
                              ),
                              child: SizedBox(
                                width: extended ? 184 : 64,
                                child: desktopFooterBuilder!(extended),
                              ),
                            ),
                      indicatorColor: colors.accentSurface10,
                      selectedIconTheme: IconThemeData(color: colors.accent),
                      selectedLabelTextStyle: TextStyle(
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                        fontSize: 14,
                        color: colors.accent,
                        fontWeight: FontWeight.w600,
                      ),
                      unselectedLabelTextStyle: TextStyle(
                        fontFamily: Theme.of(
                          context,
                        ).textTheme.bodyMedium?.fontFamily,
                        fontSize: 14,
                        color: colors.secondaryText,
                      ),
                      leading: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 24, 16, 36),
                        child: extended
                            ? SizedBox(
                                width: 184,
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.local_police_outlined,
                                      color: colors.accent,
                                      size: 32,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        appL10n.appName,
                                        maxLines: 2,
                                        style: TextStyle(
                                          fontSize: 15,
                                          fontWeight: FontWeight.w700,
                                          color: colors.primaryText,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              )
                            : Icon(
                                Icons.local_police_outlined,
                                color: colors.accent,
                                size: 32,
                              ),
                      ),
                      destinations: [
                        for (final item in items)
                          NavigationRailDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: Text(item.label),
                          ),
                      ],
                    ),
                  ),
                )
              else
                const SizedBox.shrink(),
              Expanded(child: child),
            ],
          ),
          bottomNavigationBar: fullscreen || desktop
              ? null
              : AppFrostedBar(
                  bottom: true,
                  overhang: 0,
                  backgroundColor:
                      backgroundColor ?? colors.homeScreenBackground,
                  child: SafeArea(
                    top: false,
                    minimum: const EdgeInsets.only(
                      bottom: AppDimensions.spacingL,
                    ),
                    child: AppContentFrame(
                      child: _NavigationPill(
                        selectedIndex: selectedIndex,
                        onSelected: onSelected,
                        items: items,
                      ),
                    ),
                  ),
                ),
        );
      },
    );
  }
}

class _NavigationPill extends StatelessWidget {
  const _NavigationPill({
    required this.selectedIndex,
    required this.onSelected,
    required this.items,
  });

  final int selectedIndex;
  final ValueChanged<int> onSelected;
  final List<AppNavigationItem> items;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final theme = Theme.of(context);
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 280);
    return LayoutBuilder(
      builder: (context, bounds) {
        final inset = bounds.maxWidth < 360
            ? AppDimensions.spacingM
            : AppDimensions.screenPadding;
        const gap = 6.0;
        final slotWidth = (bounds.maxWidth - 2 * (inset + gap)) / items.length;
        return Padding(
          padding: EdgeInsets.symmetric(horizontal: inset),
          child: DecoratedBox(
            key: const ValueKey('navigation-pill'),
            decoration: ShapeDecoration(
              color: colors.cardBackground,
              shape: StadiumBorder(
                side: BorderSide(
                  color: colors.primaryText.withValues(
                    alpha: colors.isDark ? .08 : .05,
                  ),
                ),
              ),
            ),
            child: Padding(
              padding: const EdgeInsets.all(gap),
              child: TweenAnimationBuilder<double>(
                tween: Tween(end: selectedIndex.toDouble()),
                duration: duration,
                curve: Curves.easeOutCubic,
                builder: (context, position, bar) => _SlidingSelection(
                  position: position,
                  count: items.length,
                  moving: position != selectedIndex,
                  child: bar!,
                ),
                // Keep native tab semantics, tooltips and hit areas. Only the
                // content scales on press, with no second Material ink pill.
                child: MediaQuery.withClampedTextScaling(
                  maxScaleFactor: ((slotWidth - 14) / 60).clamp(.9, 1.3),
                  child: Theme(
                    data: theme.copyWith(splashFactory: NoSplash.splashFactory),
                    child: NavigationBar(
                      height: 56,
                      animationDuration: Duration.zero,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onSelected,
                      labelPadding: EdgeInsets.zero,
                      indicatorColor: Colors.transparent,
                      overlayColor: WidgetStateProperty.resolveWith(
                        (states) => states.contains(WidgetState.focused)
                            ? theme.focusColor
                            : Colors.transparent,
                      ),
                      destinations: [
                        for (final item in items)
                          AppPressFeedback(
                            pressedScale: .89,
                            releaseDuration: const Duration(milliseconds: 280),
                            child: NavigationDestination(
                              icon: Icon(item.icon),
                              selectedIcon: Icon(item.selectedIcon),
                              label: item.label,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}

/// Tint the icons and labels where the moving pill actually is. Switching the
/// text color on tap would leave white text on white until the pill arrives.
class _SlidingSelection extends StatelessWidget {
  const _SlidingSelection({
    required this.position,
    required this.count,
    required this.moving,
    required this.child,
  });

  final double position;
  final int count;
  final bool moving;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final alignment = AlignmentDirectional(
      2 * position / (count - 1) - 1,
      0,
    ).resolve(Directionality.of(context));
    final icons = NavigationBarTheme.of(context).iconTheme;
    return Stack(
      children: [
        Positioned.fill(
          child: Align(
            alignment: alignment,
            child: FractionallySizedBox(
              widthFactor: 1 / count,
              heightFactor: 1,
              child: const DecoratedBox(
                key: ValueKey('navigation-selection'),
                decoration: ShapeDecoration(
                  gradient: LinearGradient(
                    begin: Alignment.topCenter,
                    end: Alignment.bottomCenter,
                    colors: [AppColors.accentFill, Color(0xFF054BBD)],
                  ),
                  shape: StadiumBorder(),
                ),
              ),
            ),
          ),
        ),
        // Isolate only the foreground while moving, so srcIn recolors the
        // glyphs without touching the background. No extra layer at rest.
        ClipRect(
          clipBehavior: moving ? Clip.antiAliasWithSaveLayer : Clip.none,
          child: CustomPaint(
            foregroundPainter: moving
                ? _SelectionTint(
                    alignment,
                    count,
                    icons?.resolve({})?.color ??
                        AppColors.of(context).secondaryText,
                    icons?.resolve({WidgetState.selected})?.color ??
                        Colors.white,
                  )
                : null,
            child: child,
          ),
        ),
      ],
    );
  }
}

class _SelectionTint extends CustomPainter {
  const _SelectionTint(this.alignment, this.count, this.idle, this.active);

  final Alignment alignment;
  final int count;
  final Color idle;
  final Color active;

  @override
  void paint(Canvas canvas, Size size) {
    final bounds = Offset.zero & size;
    final slot = alignment.inscribe(
      Size(size.width / count, size.height),
      bounds,
    );
    final paint = Paint()..blendMode = BlendMode.srcIn;
    canvas.drawRect(bounds, paint..color = idle);
    canvas.drawRRect(
      RRect.fromRectAndRadius(slot, Radius.circular(size.height / 2)),
      paint..color = active,
    );
  }

  @override
  bool shouldRepaint(_SelectionTint old) =>
      old.alignment != alignment ||
      old.count != count ||
      old.idle != idle ||
      old.active != active;
}
