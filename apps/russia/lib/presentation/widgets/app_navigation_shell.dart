import 'package:pdd_app/l10n/l10n.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';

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
    icon: Icons.sports_esports_outlined,
    selectedIcon: Icons.sports_esports_rounded,
    label: appL10n.navGames,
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
                    border: Border(right: BorderSide(color: colors.divider)),
                  ),
                  child: SafeArea(
                    right: false,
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
    final duration = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 240);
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
              shape: const StadiumBorder(),
            ),
            child: Padding(
              padding: const EdgeInsets.all(gap),
              child: Stack(
                children: [
                  Positioned.fill(
                    child: AnimatedAlign(
                      duration: duration,
                      curve: Curves.easeOutCubic,
                      alignment: AlignmentDirectional(
                        2 * selectedIndex / (items.length - 1) - 1,
                        0,
                      ),
                      child: FractionallySizedBox(
                        widthFactor: 1 / items.length,
                        heightFactor: 1,
                        child: const DecoratedBox(
                          key: ValueKey('navigation-selection'),
                          decoration: ShapeDecoration(
                            color: AppColors.accent,
                            shape: StadiumBorder(),
                          ),
                        ),
                      ),
                    ),
                  ),
                  // Long-press tooltips and tab semantics stay native. Keep the
                  // longest label inside the rounded ends on narrow phones.
                  MediaQuery.withClampedTextScaling(
                    maxScaleFactor: ((slotWidth - 14) / 60).clamp(.9, 1.3),
                    child: NavigationBar(
                      height: 56,
                      animationDuration: duration,
                      selectedIndex: selectedIndex,
                      onDestinationSelected: onSelected,
                      labelPadding: EdgeInsets.zero,
                      destinations: [
                        for (final item in items)
                          NavigationDestination(
                            icon: Icon(item.icon),
                            selectedIcon: Icon(item.selectedIcon),
                            label: item.label,
                          ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
