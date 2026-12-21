import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/data/services/game_runs_service.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_fuel_widgets.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/premium_badge.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/app_tab_header.dart';
import 'package:pdd_app/presentation/widgets/notifications_bell_button.dart';

/// Mini games that are not ready for release: their cards are not shown. The screens,
/// progress and leaderboards stay in the code; add a card id here to hide a game.
const hiddenGames = <String>{};

/// Free players see a greyscale cover with a locked PRO badge. Tapping it
/// opens the paywall for that game. A purchase starts the selected game.
/// The city uses the same badge until free runs refill.
/// Test builds (`GAME_DEBUG`, see `build_dev.py`) open them without Premium.
const premiumGames = bool.fromEnvironment('GAME_DEBUG')
    ? <String>{}
    : <String>{'parking', 'violator'};

/// The hub's presentation, shared by the live screen and layout/state checks.
/// The city stays outside the scrolling mini-game catalogue, within thumb reach.
/// Large text keeps its natural size and gets a single-column catalogue.
class GamesHubView extends StatelessWidget {
  const GamesHubView({
    super.key,
    required this.weekScore,
    this.leagueTier,
    this.cohortRank,
    this.fuelBoostUntil,
    required this.premium,
    required this.runsLoaded,
    required this.hasPendingRun,
    required this.runs,
    this.refillAt,
    required this.onCity,
    required this.onTrafficController,
    required this.onSigns,
    required this.onCrossroads,
    required this.onParking,
    this.onRoadSigns,
    this.onViolator,
    required this.onLeaderboard,
    required this.onGarage,
    this.onRefilled,
  });

  final int? weekScore;
  final int? leagueTier;
  final int? cohortRank;
  final DateTime? fuelBoostUntil;
  final int runs;
  final bool premium, runsLoaded, hasPendingRun;
  final DateTime? refillAt;
  final VoidCallback onCity,
      onTrafficController,
      onSigns,
      onCrossroads,
      onParking;
  final VoidCallback? onRoadSigns, onViolator;
  final VoidCallback onLeaderboard, onGarage;
  final VoidCallback? onRefilled;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final shortScreen = MediaQuery.sizeOf(context).height < 650;
    final ratingSemanticsLabel = [
      appL10n.ratingTitle,
      if (cohortRank != null && cohortRank! > 0) '#$cohortRank',
      if (weekScore != null && weekScore! > 0)
        appL10n.gamesWeeklyScore(weekScore!),
    ].join(', ');
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        bottom: false,
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 1000),
            child: Padding(
              padding: EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                shortScreen ? AppDimensions.spacingS : AppDimensions.spacingL,
                AppDimensions.screenPadding,
                shortScreen ? AppDimensions.spacingS : AppDimensions.spacingL,
              ),
              child: AppHeaderColumn(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  AppTabHeader(
                    title: appL10n.navGames,
                    actions: [
                      const NotificationsBellButton(),
                      const SupportChatChromeButton(),
                      RatingChromeButton(
                        key: const ValueKey('games-leaderboard'),
                        semanticsLabel: ratingSemanticsLabel,
                        onTap: onLeaderboard,
                      ),
                    ],
                  ),
                  SizedBox(
                    height: shortScreen
                        ? AppDimensions.spacingS
                        : AppDimensions.spacingL,
                  ),
                  Expanded(
                    child: LayoutBuilder(
                      builder: (context, box) {
                        final gap = box.maxHeight < 400
                            ? AppDimensions.spacingS
                            : AppDimensions.spacingM;
                        final wide =
                            box.maxWidth >= 480 &&
                            box.maxWidth > box.maxHeight * 1.15;
                        final textScaler = MediaQuery.textScalerOf(context);
                        final compactCity =
                            wide &&
                            box.maxHeight < 280 &&
                            textScaler.scale(24) > 28;
                        final cityWidth = wide
                            ? (box.maxWidth - gap) *
                                  (compactCity ? 7 / 11 : 5 / 11)
                            : box.maxWidth;
                        final compactGarageButton =
                            compactCity ||
                            cityWidth < 310 ||
                            textScaler.scale(14) > 18;
                        final now = DateTime.now();
                        final fuelBoost =
                            fuelBoostUntil != null &&
                            fuelBoostUntil!.isAfter(now);
                        final unlimited = premium || fuelBoost;
                        final waiting =
                            !unlimited &&
                            runsLoaded &&
                            !GameRunsService.canRide(
                              premium: premium,
                              runs: runs,
                              fuelBoost: fuelBoost,
                            );
                        final boostHours = fuelBoost
                            ? fuelBoostUntil!
                                  .difference(now)
                                  .inHours
                                  .clamp(1, 999)
                            : 0;
                        final city = _HubCard(
                          id: 'city',
                          title: appL10n.gameCityTitle,
                          caption: hasPendingRun && !waiting
                              ? appL10n.gamesResumeRide
                              : null,
                          onTap: onCity,
                          featured: true,
                          compact: compactCity,
                          // No free runs left: Premium only until they refill.
                          locked: waiting,
                          semanticDetails: [
                            if (fuelBoost && !premium)
                              appL10n.ratingFuelBoostBadge(boostHours),
                            if (waiting) appL10n.gameFuelEmptyTitle,
                            if (!unlimited && runsLoaded && runs > 0)
                              appL10n.gamesRunsFraction(
                                runs,
                                GameRunsService.maxRuns,
                              ),
                            if (!unlimited && runsLoaded && refillAt != null)
                              appL10n.gamesRefillIn(
                                gameFuelCountdown(refillAt),
                              ),
                          ].join(', '),
                          footer: !premium && runsLoaded
                              ? fuelBoost
                                    ? Padding(
                                        padding: const EdgeInsets.only(
                                          top: AppDimensions.spacingS,
                                        ),
                                        child: _RunMetric(
                                          icon: Icons.local_gas_station_rounded,
                                          text: appL10n.ratingFuelBoostBadge(
                                            boostHours,
                                          ),
                                        ),
                                      )
                                    : _RunsFooter(
                                        runs: runs,
                                        refillAt: refillAt,
                                        onRefilled: onRefilled,
                                      )
                              : null,
                          trailingAction: _CityGarageButton(
                            compact: compactGarageButton,
                            onTap: onGarage,
                          ),
                          trailingReserveWidth: compactCity
                              ? 0
                              : (compactGarageButton
                                    ? AppChromeIconButton.size +
                                          AppDimensions.spacingM
                                    : 120),
                        );
                        Widget catalogue() => _MiniGamesCatalogue(
                          gap: gap,
                          premium: premium,
                          onTrafficController: onTrafficController,
                          onSigns: onSigns,
                          onCrossroads: onCrossroads,
                          onParking: onParking,
                          onRoadSigns: onRoadSigns,
                          onViolator: onViolator,
                        );
                        if (wide) {
                          return Row(
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              Expanded(
                                flex: compactCity ? 4 : 6,
                                child: catalogue(),
                              ),
                              SizedBox(width: gap),
                              Expanded(flex: compactCity ? 7 : 5, child: city),
                            ],
                          );
                        }
                        // The card sizes itself to its text. Only the catalogue
                        // scrolls, even when the device's font size is enlarged.
                        return Column(
                          crossAxisAlignment: CrossAxisAlignment.stretch,
                          children: [
                            Expanded(child: catalogue()),
                            SizedBox(height: gap),
                            ConstrainedBox(
                              constraints: BoxConstraints(
                                minHeight: (box.maxHeight * .30).clamp(
                                  156,
                                  210,
                                ),
                              ),
                              child: city,
                            ),
                          ],
                        );
                      },
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Кнопка Гаража внутри карточки «Живой город»: та же высота 40 и скругление 12,
/// что у кнопок шапки. На узких экранах и при крупном шрифте сворачивается в иконку 40×40.
class _CityGarageButton extends StatelessWidget {
  const _CityGarageButton({required this.onTap, this.compact = false});

  final VoidCallback onTap;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final background = isDark ? colors.gray : colors.cardBackground;
    final foreground = colors.primaryText;
    final borderRadius = BorderRadius.circular(AppChromeIconButton.radius);

    return Semantics(
      container: true,
      button: true,
      label: appL10n.gamesGarageTitle,
      onTap: onTap,
      excludeSemantics: true,
      child: Tooltip(
        message: appL10n.gamesGarageTitle,
        child: Material(
          key: const ValueKey('games-garage'),
          color: background,
          shape: RoundedRectangleBorder(
            borderRadius: borderRadius,
            side: isDark
                ? BorderSide(color: AppColors.white.withValues(alpha: 0.14))
                : BorderSide.none,
          ),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            onTap: onTap,
            child: ConstrainedBox(
              constraints: const BoxConstraints(
                minWidth: AppChromeIconButton.size,
                minHeight: AppChromeIconButton.size,
              ),
              child: Padding(
                padding: EdgeInsets.symmetric(horizontal: compact ? 0 : 12),
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.directions_car_rounded,
                      size: 18,
                      color: foreground,
                    ),
                    if (!compact) ...[
                      const SizedBox(width: 6),
                      Text(
                        appL10n.gamesGarageTitle,
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 13.5,
                          height: 1.0,
                          fontWeight: FontWeight.w600,
                          color: foreground,
                        ),
                      ),
                    ],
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

/// The mini-game catalogue scrolls without displacing the city.
class _MiniGamesCatalogue extends StatelessWidget {
  const _MiniGamesCatalogue({
    required this.gap,
    required this.premium,
    required this.onTrafficController,
    required this.onSigns,
    required this.onCrossroads,
    required this.onParking,
    this.onRoadSigns,
    this.onViolator,
  });
  final double gap;
  final bool premium;
  final VoidCallback onTrafficController, onSigns, onCrossroads, onParking;
  final VoidCallback? onRoadSigns, onViolator;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, box) {
      final scaledTitle = MediaQuery.textScalerOf(context).scale(18);
      final columns = scaledTitle > 24 || box.maxWidth < 280
          ? 1
          : box.maxWidth >= 600
          ? 3
          : 2;
      final tiles = _tiles(
        titleSize: columns > 1 && box.maxWidth < 320 ? 15.0 : 18.0,
      ).where((tile) => !hiddenGames.contains(tile.id)).toList();
      final rows = (tiles.length / columns).ceil();
      final rowHeight = math.max(
        columns == 1
            ? math.max(110 + scaledTitle * 3, box.maxWidth * .9)
            : 118.0,
        (box.maxHeight - gap * (rows - 1)) / rows,
      );
      return _CatalogueScroll(
        overflow: rowHeight * rows + gap * (rows - 1) > box.maxHeight + .5,
        child: Column(
          children: [
            for (var row = 0; row < rows; row++) ...[
              if (row > 0) SizedBox(height: gap),
              SizedBox(
                height: rowHeight,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var col = 0; col < columns; col++) ...[
                      if (col > 0) SizedBox(width: gap),
                      Expanded(
                        child: row * columns + col < tiles.length
                            ? tiles[row * columns + col]
                            : const SizedBox(),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
      );
    },
  );

  List<_HubCard> _tiles({required double titleSize}) => [
    _HubCard(
      id: 'signs',
      title: appL10n.gamesSignsTitle,
      titleSize: titleSize,
      onTap: onSigns,
    ),
    _HubCard(
      id: 'road_signs',
      title: appL10n.gamesRoadSignsTitle,
      titleSize: titleSize,
      onTap: onRoadSigns,
    ),
    _HubCard(
      id: 'regulator',
      title: appL10n.gameTrafficControllerTitle,
      titleSize: titleSize,
      onTap: onTrafficController,
    ),
    _HubCard(
      id: 'crossroads',
      title: appL10n.gamesCrossroadsTitle,
      titleSize: titleSize,
      onTap: onCrossroads,
    ),
    _HubCard(
      id: 'violator',
      title: appL10n.gamesViolatorTitle,
      titleSize: titleSize,
      onTap: onViolator,
      locked: _locked('violator'),
    ),
    _HubCard(
      id: 'parking',
      title: appL10n.gamesParkingTitle,
      titleSize: titleSize,
      onTap: onParking,
      locked: _locked('parking'),
    ),
  ];

  bool _locked(String id) => !premium && premiumGames.contains(id);
}

class _CatalogueScroll extends StatefulWidget {
  const _CatalogueScroll({required this.overflow, required this.child});
  final bool overflow;
  final Widget child;

  @override
  State<_CatalogueScroll> createState() => _CatalogueScrollState();
}

class _CatalogueScrollState extends State<_CatalogueScroll> {
  final _controller = ScrollController();

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Scrollbar(
    controller: _controller,
    thumbVisibility: widget.overflow,
    thickness: 3,
    child: SingleChildScrollView(
      clipBehavior: Clip.none,
      key: const ValueKey('games-scroll'),
      controller: _controller,
      child: widget.child,
    ).withScrollFade(underHeader: true),
  );
}

class _HubCard extends StatelessWidget {
  const _HubCard({
    required this.id,
    required this.title,
    this.caption,
    this.onTap,
    this.featured = false,
    this.locked = false,
    this.compact = false,
    this.semanticDetails = '',
    this.titleSize = 18,
    this.footer,
    this.trailingAction,
    this.trailingReserveWidth = 0,
  });

  final String id, title;
  final String? caption;
  final VoidCallback? onTap;
  final bool featured, locked, compact;
  final String semanticDetails;
  final double titleSize;
  final Widget? footer;
  final Widget? trailingAction;
  final double trailingReserveWidth;

  @override
  Widget build(BuildContext context) {
    final launch = onTap;
    final enabled = launch != null;
    final premiumOnly = locked;
    final animation = MediaQuery.disableAnimationsOf(context)
        ? Duration.zero
        : const Duration(milliseconds: 260);
    final heading = Text(
      title,
      textAlign: featured ? TextAlign.start : TextAlign.center,
      style: TextStyle(
        fontSize: featured ? (compact ? 20 : 24) : titleSize,
        height: 1.15,
        fontWeight: FontWeight.w700,
        color: featured ? AppColors.white : AppColors.of(context).primaryText,
      ),
    );
    final cardBody = Semantics(
      key: ValueKey('games-card-$id'),
      button: true,
      enabled: enabled,
      label: [
        title,
        if (premiumOnly) appL10n.gamesPremiumBadge,
        ?caption,
        if (semanticDetails.isNotEmpty) semanticDetails,
      ].join(', '),
      hint: premiumOnly ? appL10n.gamesPremiumHint : null,
      excludeSemantics: true,
      onTap: launch,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
        child: Stack(
          alignment: Alignment.bottomLeft,
          fit: featured ? StackFit.passthrough : StackFit.expand,
          children: [
            _Desaturated(
              amount: premiumOnly ? 1 : 0,
              duration: animation,
              child: featured
                  ? _CityCover(
                      compact: compact,
                      trailingReserveWidth: trailingReserveWidth,
                      title: heading,
                      caption: caption,
                      footer: footer,
                    )
                  : _MiniCover(
                      id: id,
                      horizontalPadding: titleSize < 18
                          ? AppDimensions.spacingS
                          : AppDimensions.spacingM,
                      title: heading,
                      locked: premiumOnly,
                      duration: animation,
                    ),
            ),
            Positioned(
              top: AppDimensions.spacingS,
              right: AppDimensions.spacingS,
              child: IgnorePointer(
                // The badge leaves with a short fade once Premium arrives.
                child: AnimatedSwitcher(
                  duration: animation,
                  switchInCurve: Curves.easeOutBack,
                  switchOutCurve: Curves.easeIn,
                  transitionBuilder: (child, animation) => FadeTransition(
                    opacity: animation,
                    child: ScaleTransition(scale: animation, child: child),
                  ),
                  child: premiumOnly
                      ? const PremiumBadge.locked(
                          key: ValueKey('games-premium-badge'),
                        )
                      : const SizedBox.shrink(),
                ),
              ),
            ),
            if (enabled)
              Positioned.fill(
                child: Material(
                  type: MaterialType.transparency,
                  child: InkWell(
                    onTap: launch,
                    excludeFromSemantics: true,
                    splashColor: Colors.white24,
                    highlightColor: Colors.white10,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
    if (trailingAction == null) {
      return RepaintBoundary(child: cardBody);
    }
    return RepaintBoundary(
      child: Stack(
        fit: featured ? StackFit.passthrough : StackFit.expand,
        children: [
          cardBody,
          Positioned(
            top: compact ? AppDimensions.spacingS : null,
            left: compact ? AppDimensions.spacingS : null,
            right: compact ? null : AppDimensions.spacingL,
            bottom: compact ? null : AppDimensions.spacingL,
            child: trailingAction!,
          ),
        ],
      ),
    );
  }
}

/// The cover fading between colour (0) and black and white (1).
class _Desaturated extends StatelessWidget {
  const _Desaturated({
    required this.amount,
    required this.duration,
    required this.child,
  });
  final double amount;
  final Duration duration;
  final Widget child;

  @override
  Widget build(BuildContext context) => TweenAnimationBuilder<double>(
    tween: Tween(end: amount),
    duration: duration,
    curve: Curves.easeOut,
    child: child,
    builder: (context, t, child) {
      final cover = t <= 0
          ? child!
          : ColorFiltered(colorFilter: _grey(t), child: child);
      return cover;
    },
  );

  /// Rec. 709 luminance mixed with the original colour by `t`.
  static ColorFilter _grey(double t) {
    final s = 1 - t;
    const r = .2126, g = .7152, b = .0722;
    return ColorFilter.matrix([
      r * t + s, g * t, b * t, 0, 0, //
      r * t, g * t + s, b * t, 0, 0, //
      r * t, g * t, b * t + s, 0, 0, //
      0, 0, 0, 1, 0,
    ]);
  }
}

/// The art has alpha. Its surface and title adapt to the app theme.
class _MiniCover extends StatelessWidget {
  const _MiniCover({
    required this.id,
    required this.horizontalPadding,
    required this.locked,
    required this.duration,
    required this.title,
  });

  final String id;
  final double horizontalPadding;
  final bool locked;
  final Duration duration;
  final Widget title;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final tint = switch (id) {
      'signs' => const Color(0xFFFF7858),
      'road_signs' => const Color(0xFF509FFF),
      'regulator' => const Color(0xFF978AEB),
      'crossroads' => const Color(0xFF3CC6A2),
      'violator' => const Color(0xFFFFB333),
      'parking' => const Color(0xFF51AEE8),
      _ => colors.accent,
    };
    final surface = locked && !colors.isDark
        ? colors.gray
        : colors.cardBackground;
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: RadialGradient(
          center: const Alignment(0, -.45),
          radius: 1.05,
          colors: [
            Color.alphaBlend(
              tint.withValues(alpha: colors.isDark ? .28 : .24),
              surface,
            ),
            Color.alphaBlend(
              tint.withValues(alpha: colors.isDark ? .035 : .10),
              surface,
            ),
          ],
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          horizontalPadding,
          8,
          horizontalPadding,
          12,
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: AnimatedPadding(
                duration: duration,
                padding: EdgeInsets.only(top: locked ? 22 : 4),
                child: FractionallySizedBox(
                  heightFactor: .9,
                  widthFactor: .85,
                  child: _CoverImage(id),
                ),
              ),
            ),
            const SizedBox(height: 6),
            FittedBox(fit: BoxFit.scaleDown, child: title),
          ],
        ),
      ),
    );
  }
}

/// The title and live status take their natural height first. The vehicle
/// fills the remaining space, including when the countdown wraps.
class _CityCover extends StatelessWidget {
  const _CityCover({
    required this.compact,
    required this.trailingReserveWidth,
    required this.title,
    this.caption,
    this.footer,
  });

  final bool compact;
  final double trailingReserveWidth;
  final Widget title;
  final String? caption;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final dark = AppColors.of(context).isDark;
    final labels = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        title,
        if (caption case final text?) ...[
          const SizedBox(height: AppDimensions.spacingXS),
          Text(
            text,
            style: const TextStyle(
              fontSize: 13,
              height: 1.25,
              fontWeight: FontWeight.w600,
              color: AppColors.white,
            ),
          ),
        ],
        if (!compact) ?footer,
      ],
    );
    final details = Padding(
      padding: EdgeInsets.fromLTRB(
        AppDimensions.spacingL,
        0,
        AppDimensions.spacingL + trailingReserveWidth,
        compact ? AppDimensions.spacingS : AppDimensions.spacingL,
      ),
      child: compact
          ? FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.bottomLeft,
              child: labels,
            )
          : labels,
    );
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: dark
              ? const [Color(0xFF425872), Color(0xFF202A38), Color(0xFF1E2632)]
              : const [Color(0xFF91C5FF), Color(0xFF3366AA), Color(0xFF214683)],
          stops: [
            0,
            MediaQuery.textScalerOf(context).scale(24) > 32 ? .26 : .55,
            1,
          ],
        ),
      ),
      child: IntrinsicHeight(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: SizedBox(
                height: compact ? AppChromeIconButton.size + 16 : 64,
                child: const Padding(
                  padding: EdgeInsets.symmetric(vertical: 6),
                  child: Center(
                    child: AspectRatio(aspectRatio: 1.5, child: _CityCar()),
                  ),
                ),
              ),
            ),
            if (compact) Flexible(child: details) else details,
          ],
        ),
      ),
    );
  }
}

class _CityCar extends StatelessWidget {
  const _CityCar();

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      Transform.scale(
        scaleX: 1.45,
        scaleY: .26,
        alignment: const Alignment(0, .83),
        child: const DecoratedBox(
          decoration: BoxDecoration(
            gradient: RadialGradient(
              colors: [Color(0x95000E21), Color(0x00000E21)],
            ),
          ),
        ),
      ),
      const _CoverImage('city'),
    ],
  );
}

class _CoverImage extends StatelessWidget {
  const _CoverImage(this.id);
  final String id;

  @override
  Widget build(BuildContext context) => Image.asset(
    'assets/images/games/hub_$id.webp',
    fit: BoxFit.contain,
    filterQuality: FilterQuality.medium,
    gaplessPlayback: true,
  );
}

class _RunsFooter extends StatelessWidget {
  const _RunsFooter({
    required this.runs,
    required this.refillAt,
    this.onRefilled,
  });
  final int runs;
  final DateTime? refillAt;
  final VoidCallback? onRefilled;

  @override
  Widget build(BuildContext context) => Padding(
    key: const ValueKey('games-runs-status'),
    padding: const EdgeInsets.only(top: AppDimensions.spacingS),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        if (runs > 0)
          _RunMetric(
            icon: Icons.local_gas_station_rounded,
            text: appL10n.gamesRunsFraction(runs, GameRunsService.maxRuns),
          ),
        if (refillAt != null) ...[
          if (runs > 0) const SizedBox(height: AppDimensions.spacingXS),
          _RefillCountdown(at: refillAt!, onRefilled: onRefilled),
        ],
      ],
    ),
  );
}

class _RunMetric extends StatelessWidget {
  const _RunMetric({required this.icon, required this.text});
  final IconData icon;
  final String text;

  @override
  Widget build(BuildContext context) => Row(
    mainAxisSize: MainAxisSize.min,
    children: [
      Icon(icon, size: 16, color: AppColors.of(context).gold),
      const SizedBox(width: 5),
      Flexible(
        child: Text(
          text,
          style: const TextStyle(
            fontSize: 13,
            height: 1.25,
            fontWeight: FontWeight.w600,
            color: AppColors.white,
          ),
        ),
      ),
    ],
  );
}

/// Only the small countdown repaints each second, not the cover images.
class _RefillCountdown extends StatefulWidget {
  const _RefillCountdown({required this.at, this.onRefilled});
  final DateTime at;
  final VoidCallback? onRefilled;
  @override
  State<_RefillCountdown> createState() => _RefillCountdownState();
}

class _RefillCountdownState extends State<_RefillCountdown> {
  Timer? _timer;
  bool _notified = false;
  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      if (!DateTime.now().isBefore(widget.at) && !_notified) {
        _notified = true;
        widget.onRefilled?.call();
      }
      setState(() {});
    });
  }

  @override
  void didUpdateWidget(covariant _RefillCountdown oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.at != widget.at) _notified = false;
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: Text(
      appL10n.gamesRefillIn(gameFuelCountdown(widget.at)),
      style: const TextStyle(
        fontSize: 12,
        height: 1.2,
        color: AppColors.white,
        fontFeatures: [FontFeature.tabularFigures()],
      ),
    ),
  );
}
