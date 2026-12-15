import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/core/layout/app_content_frame.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/models/rating_models.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/screens/game/widgets/game_garage.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';

/// Наглядный экран всех 6 лиг:
/// 1) Сцена текущей лиги с крупной 3D-эмблемой и понятным статусом этой недели;
/// 2) Вертикальная лестница 6 лиг (от «Легенды ПДД» сверху до «Курсанта» внизу)
///    с условиями перехода и 3D-машинами Гаража для наградных покрасок 4–6 лиг.
class LeaguesScreen extends StatelessWidget {
  const LeaguesScreen({super.key, required this.overview});

  final RatingOverview overview;

  static Future<void> show(
    BuildContext context, {
    required RatingOverview overview,
  }) {
    return Navigator.of(context).push<void>(
      MaterialPageRoute(builder: (_) => LeaguesScreen(overview: overview)),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final currentTier = overview.league.tier.clamp(1, RatingLeague.all.length);
    final peakLeague = overview.peakLeague.clamp(1, RatingLeague.all.length);
    final unlocked = overview.unlockedPaints.toSet();
    final tiers = RatingLeague.all.reversed.toList(growable: false);
    final bottomInset = MediaQuery.paddingOf(context).bottom;

    return AppContentFrame(
      maxWidth: AppContentFrame.readingWidth,
      child: Scaffold(
        backgroundColor: colors.background,
        body: AnnotatedRegion<SystemUiOverlayStyle>(
          value: SystemUiOverlayStyle(
            statusBarColor: Colors.transparent,
            statusBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
            systemStatusBarContrastEnforced: false,
            systemNavigationBarColor: colors.cardBackground,
            systemNavigationBarIconBrightness: isDark
                ? Brightness.light
                : Brightness.dark,
            systemNavigationBarDividerColor: Colors.transparent,
            systemNavigationBarContrastEnforced: false,
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              SafeArea(
                bottom: false,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingM,
                  ),
                  child: Row(
                    children: [
                      AppChromeIconButton(
                        icon: Icons.arrow_back_ios_new_rounded,
                        onTap: () {
                          HapticFeedbackHelper.tap();
                          Navigator.maybePop(context);
                        },
                      ),
                      const SizedBox(width: AppDimensions.spacingS),
                      Expanded(
                        child: Text(
                          appL10n.ratingLeaguesAction,
                          textAlign: TextAlign.center,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontSize: 20,
                            fontWeight: FontWeight.w700,
                            color: colors.primaryText,
                          ),
                        ),
                      ),
                      const SizedBox(width: AppDimensions.spacingS + 40),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: ListView(
                  padding: EdgeInsets.fromLTRB(
                    AppDimensions.screenPadding,
                    2,
                    AppDimensions.screenPadding,
                    AppDimensions.spacingXL + bottomInset,
                  ),
                  children: [
                    _CurrentLeagueHeroCard(overview: overview),
                    const SizedBox(height: 18),
                    for (var i = 0; i < tiers.length; i++)
                      _LeaguePathNode(
                        league: tiers[i],
                        currentTier: currentTier,
                        isFirst: i == 0,
                        isLast: i == tiers.length - 1,
                        paintId: GameGarageService.paintForLeagueTier(
                          tiers[i].tier,
                        ),
                        paintUnlocked: _isPaintUnlocked(
                          tiers[i].tier,
                          peakLeague,
                          unlocked,
                        ),
                      ),
                    const SizedBox(height: 8),
                    Padding(
                      padding: const EdgeInsets.symmetric(horizontal: 12),
                      child: Text(
                        appL10n.ratingLeaguesFooterNote,
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 12.5,
                          height: 1.35,
                          color: colors.secondaryText,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  static bool _isPaintUnlocked(
    int tier,
    int peakLeague,
    Set<String> unlocked,
  ) {
    final paint = GameGarageService.paintForLeagueTier(tier);
    if (paint == null) return false;
    return peakLeague >= tier || unlocked.contains(paint);
  }
}

/// Верхняя сцена текущей лиги: мягкий металлический фон (как в экране ачивок),
/// крупная 3D-эмблема и одна чёткая строка статуса на этой неделе.
class _CurrentLeagueHeroCard extends StatelessWidget {
  const _CurrentLeagueHeroCard({required this.overview});

  final RatingOverview overview;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final tier = overview.league.tier.clamp(1, RatingLeague.all.length);
    final style = LeagueStyle.of(tier);
    final totalLeagues = RatingLeague.all.length;
    final countdown = _formatCountdown(
      overview.cohort.endsAt ?? overview.weekEndsAt,
    );
    final stepMeta = countdown != null
        ? appL10n.ratingLeagueBannerMeta(tier, totalLeagues, countdown)
        : appL10n.ratingLeagueStepOfTotal(tier, totalLeagues);
    final status = _resolveHeroStatus(overview, colors);

    final base = isDark ? const Color(0xFF1C1D22) : Colors.white;
    final tint = isDark ? style.secondary : style.primary;
    final radius = BorderRadius.circular(24);
    const double emblemSize = 96;
    const double emblemTop = 20;

    return DecoratedBox(
      key: const ValueKey('leagues-hero-card'),
      decoration: BoxDecoration(
        borderRadius: radius,
        gradient: LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            Color.lerp(base, tint, isDark ? 0.36 : 0.20)!,
            Color.lerp(base, tint, isDark ? 0.16 : 0.08)!,
          ],
        ),
        border: Border.all(
          color: (isDark ? style.primary : tint).withValues(
            alpha: isDark ? 0.28 : 0.24,
          ),
        ),
      ),
      child: ClipRRect(
        borderRadius: radius,
        child: Stack(
          children: [
            Positioned.fill(
              child: CustomPaint(
                painter: _LeagueHeroStagePainter(
                  glowColor: style.glow,
                  isDark: isDark,
                  emblemSize: emblemSize,
                  emblemTop: emblemTop,
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, emblemTop, 16, 16),
              child: Column(
                children: [
                  LeagueEmblem(
                    tier: tier,
                    size: emblemSize,
                    highQuality: true,
                  ),
                  const SizedBox(height: 10),
                  Text(
                    stepMeta,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: FontWeight.w600,
                      color: style.ink(isDark),
                      fontFeatures: const [FontFeature.tabularFigures()],
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    LeagueStyle.localizedName(tier),
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontSize: 23,
                      fontWeight: FontWeight.w800,
                      height: 1.15,
                      color: colors.primaryText,
                    ),
                  ),
                  const SizedBox(height: 14),
                  Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 13,
                      vertical: 11,
                    ),
                    decoration: BoxDecoration(
                      color: colors.cardBackground.withValues(
                        alpha: isDark ? 0.72 : 0.88,
                      ),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Container(
                          width: 34,
                          height: 34,
                          decoration: BoxDecoration(
                            color: status.color.withValues(
                              alpha: isDark ? 0.20 : 0.13,
                            ),
                            borderRadius: BorderRadius.circular(11),
                          ),
                          child: Icon(
                            status.icon,
                            size: 19,
                            color: status.color,
                          ),
                        ),
                        const SizedBox(width: 11),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                status.headline,
                                style: TextStyle(
                                  fontSize: 14,
                                  fontWeight: FontWeight.w700,
                                  height: 1.2,
                                  color: colors.primaryText,
                                  fontFeatures: const [
                                    FontFeature.tabularFigures(),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 2),
                              Text(
                                status.subtitle,
                                style: TextStyle(
                                  fontSize: 12.5,
                                  height: 1.25,
                                  color: colors.secondaryText,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  static _HeroStatus _resolveHeroStatus(
    RatingOverview overview,
    AppThemeColors colors,
  ) {
    final tier = overview.league.tier.clamp(1, RatingLeague.all.length);
    final cohort = overview.cohort;
    final me = cohort.me ?? cohort.top.where((e) => e.isMe).firstOrNull;
    final rank = me?.rank ?? 0;

    if (cohort.isEmpty || rank <= 0) {
      return _HeroStatus(
        icon: Icons.play_arrow_rounded,
        color: colors.accent,
        headline: appL10n.ratingLeagueHeroIdle,
        subtitle: appL10n.ratingLeagueHeroIdleHint,
      );
    }

    final promoteCount = tier < RatingLeague.all.length
        ? (cohort.zones.promoteCount > 0
              ? cohort.zones.promoteCount
              : overview.league.promoteTop)
        : 0;
    final demoteCount = tier > 1
        ? (cohort.zones.demoteCount > 0
              ? cohort.zones.demoteCount
              : overview.league.demoteBottom)
        : 0;
    final total = cohort.total > 0 ? cohort.total : cohort.top.length;
    final inDemote =
        demoteCount > 0 && total > demoteCount && rank > total - demoteCount;

    if (promoteCount > 0 && rank <= promoteCount) {
      return _HeroStatus(
        icon: Icons.arrow_upward_rounded,
        color: colors.green,
        headline: appL10n.ratingLeagueHeroPromote(
          rank,
          LeagueStyle.localizedName(tier + 1),
        ),
        subtitle: appL10n.ratingLeagueHeroHoldTop(promoteCount),
      );
    }

    if (inDemote) {
      return _HeroStatus(
        icon: Icons.arrow_downward_rounded,
        color: colors.red,
        headline: appL10n.ratingLeagueHeroDemote(rank),
        subtitle: appL10n.ratingLeagueHeroClimbOut,
      );
    }

    if (tier >= RatingLeague.all.length) {
      return _HeroStatus(
        icon: Icons.emoji_events_rounded,
        color: colors.gold,
        headline: appL10n.ratingLeagueHeroMaxSafe(rank),
        subtitle: appL10n.ratingLeagueHeroMaxStay,
      );
    }

    return _HeroStatus(
      icon: Icons.flag_rounded,
      color: colors.accent,
      headline: appL10n.ratingLeagueHeroAimTop(rank, promoteCount),
      subtitle: appL10n.ratingLeagueHeroNextLeague(
        LeagueStyle.localizedName(tier + 1),
      ),
    );
  }

  static String? _formatCountdown(DateTime? end) {
    if (end == null) return null;
    final remaining = end.difference(DateTime.now());
    final hoursLeft = remaining <= Duration.zero
        ? 0
        : ((remaining.inMinutes + 59) ~/ 60).clamp(1, 168);
    return hoursLeft >= 24
        ? appL10n.ratingEndsInDaysHours(hoursLeft ~/ 24, hoursLeft % 24)
        : appL10n.ratingEndsInHours(hoursLeft);
  }
}

class _HeroStatus {
  const _HeroStatus({
    required this.icon,
    required this.color,
    required this.headline,
    required this.subtitle,
  });

  final IconData icon;
  final Color color;
  final String headline;
  final String subtitle;
}

/// Мягкое сияние и деликатные лучи позади крупной 3D-эмблемы — в той же
/// визуальной системе, что карточки достижений (`AchievementTierBackground`).
class _LeagueHeroStagePainter extends CustomPainter {
  const _LeagueHeroStagePainter({
    required this.glowColor,
    required this.isDark,
    required this.emblemSize,
    required this.emblemTop,
  });

  final Color glowColor;
  final bool isDark;
  final double emblemSize;
  final double emblemTop;

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, emblemTop + emblemSize * 0.48);
    final light = isDark ? glowColor : Colors.white;
    final reach = emblemSize * 1.25;
    final bounds = Rect.fromCircle(center: c, radius: reach);

    canvas.saveLayer(bounds, Paint());
    final rayPaint = Paint()
      ..color = light.withValues(alpha: isDark ? 0.11 : 0.34);
    const count = 12;
    const halfWidth = 0.08;
    for (var i = 0; i < count; i++) {
      final a = i * 2 * math.pi / count - math.pi / 2;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx, c.dy)
          ..lineTo(
            c.dx + reach * math.cos(a - halfWidth),
            c.dy + reach * math.sin(a - halfWidth),
          )
          ..lineTo(
            c.dx + reach * math.cos(a + halfWidth),
            c.dy + reach * math.sin(a + halfWidth),
          )
          ..close(),
        rayPaint,
      );
    }
    canvas.drawRect(
      bounds,
      Paint()
        ..blendMode = BlendMode.dstIn
        ..shader = const RadialGradient(
          colors: [Colors.white, Color(0x80FFFFFF), Color(0x00FFFFFF)],
          stops: [0, 0.5, 1],
        ).createShader(bounds),
    );
    canvas.restore();

    final glowR = emblemSize * 0.72;
    canvas.drawCircle(
      c,
      glowR,
      Paint()
        ..shader = RadialGradient(
          colors: [
            light.withValues(alpha: isDark ? 0.30 : 0.75),
            light.withValues(alpha: isDark ? 0.10 : 0.26),
            light.withValues(alpha: 0),
          ],
          stops: const [0, 0.55, 1],
        ).createShader(Rect.fromCircle(center: c, radius: glowR)),
    );
  }

  @override
  bool shouldRepaint(_LeagueHeroStagePainter old) =>
      old.glowColor != glowColor ||
      old.isDark != isDark ||
      old.emblemSize != emblemSize ||
      old.emblemTop != emblemTop;
}

/// Один шаг вертикальной лестницы лиг с соединительной линией прогресса слева
/// и иллюстрированной карточкой лиги справа.
class _LeaguePathNode extends StatelessWidget {
  const _LeaguePathNode({
    required this.league,
    required this.currentTier,
    required this.isFirst,
    required this.isLast,
    this.paintId,
    this.paintUnlocked = false,
  });

  final RatingLeague league;
  final int currentTier;
  final bool isFirst;
  final bool isLast;
  final String? paintId;
  final bool paintUnlocked;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final style = LeagueStyle.of(league.tier);
    final isCurrent = league.tier == currentTier;
    final isPassed = league.tier < currentTier;
    final largeText = MediaQuery.textScalerOf(context).scale(14) > 20;

    // Вертикальная линия идёт снизу вверх (от 1-й лиги к 6-й):
    // нижний отрезок пройден, если эта лига уже достигнута (tier <= currentTier);
    // верхний отрезок пройден, если текущая лига выше этой (tier < currentTier).
    final bottomLineActive = league.tier <= currentTier;
    final topLineActive = league.tier < currentTier;
    final activeTrack = colors.green;
    final mutedTrack = colors.secondaryText.withValues(
      alpha: isDark ? 0.24 : 0.18,
    );

    final cardFill = isCurrent
        ? Color.lerp(
            colors.cardBackground,
            style.softBackground(isDark),
            isDark ? 0.55 : 0.50,
          )!
        : colors.cardBackground;

    return IntrinsicHeight(
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SizedBox(
            width: 20,
            child: Column(
              children: [
                SizedBox(
                  height: 33,
                  child: isFirst
                      ? null
                      : Center(
                          child: Container(
                            width: 2.5,
                            color: topLineActive ? activeTrack : mutedTrack,
                          ),
                        ),
                ),
                _RailDot(
                  isCurrent: isCurrent,
                  isPassed: isPassed,
                  accent: style.primary,
                ),
                Expanded(
                  child: isLast
                      ? const SizedBox.shrink()
                      : Center(
                          child: Container(
                            width: 2.5,
                            color: bottomLineActive ? activeTrack : mutedTrack,
                          ),
                        ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 6),
          Expanded(
            child: Padding(
              padding: EdgeInsets.only(bottom: isLast ? 4 : 10),
              child: Container(
                key: ValueKey('league-card-${league.tier}'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: cardFill,
                  borderRadius: BorderRadius.circular(20),
                  border: isCurrent
                      ? Border.all(
                          color: style.primary.withValues(
                            alpha: isDark ? 0.65 : 0.50,
                          ),
                          width: 1.5,
                        )
                      : null,
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        LeagueEmblem(tier: league.tier, size: 54),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Flexible(
                                    child: Text(
                                      LeagueStyle.localizedName(league.tier),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        fontSize: 16.5,
                                        fontWeight: FontWeight.w700,
                                        color: colors.primaryText,
                                      ),
                                    ),
                                  ),
                                  if (isCurrent) ...[
                                    const SizedBox(width: 7),
                                    Container(
                                      padding: const EdgeInsets.symmetric(
                                        horizontal: 8,
                                        vertical: 2.5,
                                      ),
                                      decoration: BoxDecoration(
                                        color: colors.accent,
                                        borderRadius: BorderRadius.circular(
                                          999,
                                        ),
                                      ),
                                      child: Text(
                                        appL10n.ratingLeagueHereBadge,
                                        style: const TextStyle(
                                          fontSize: 11,
                                          fontWeight: FontWeight.w700,
                                          color: AppColors.white,
                                        ),
                                      ),
                                    ),
                                  ] else if (isPassed) ...[
                                    const SizedBox(width: 6),
                                    Icon(
                                      Icons.check_circle_rounded,
                                      size: 17,
                                      color: colors.green,
                                    ),
                                  ],
                                ],
                              ),
                              const SizedBox(height: 6),
                              Wrap(
                                spacing: 5,
                                runSpacing: 5,
                                children: [
                                  if (league.promoteTop > 0)
                                    _RuleChip(
                                      icon: Icons.arrow_upward_rounded,
                                      label: appL10n.ratingLeagueRulePromote(
                                        league.promoteTop,
                                      ),
                                      color: colors.green,
                                      fill: colors.green.withValues(
                                        alpha: isDark ? 0.16 : 0.11,
                                      ),
                                    )
                                  else
                                    _RuleChip(
                                      icon: Icons.emoji_events_rounded,
                                      label: appL10n.ratingLeagueRulePeak,
                                      color: style.ink(isDark),
                                      fill: style.softBackground(isDark),
                                    ),
                                  if (league.safe || league.demoteBottom == 0)
                                    _RuleChip(
                                      icon: Icons.shield_outlined,
                                      label: appL10n.ratingLeagueRuleNoDrop,
                                      color: colors.secondaryText,
                                      fill: colors.searchFieldFill,
                                    )
                                  else
                                    _RuleChip(
                                      icon: Icons.arrow_downward_rounded,
                                      label: appL10n.ratingLeagueRuleDemote(
                                        league.demoteBottom,
                                      ),
                                      color: colors.red,
                                      fill: colors.red.withValues(
                                        alpha: isDark ? 0.14 : 0.08,
                                      ),
                                    ),
                                ],
                              ),
                            ],
                          ),
                        ),
                      ],
                    ),
                    if (paintId != null) ...[
                      const SizedBox(height: 12),
                      _GarageRewardTray(
                        paintId: paintId!,
                        unlocked: paintUnlocked,
                        largeText: largeText,
                      ),
                    ],
                  ],
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _RailDot extends StatelessWidget {
  const _RailDot({
    required this.isCurrent,
    required this.isPassed,
    required this.accent,
  });

  final bool isCurrent;
  final bool isPassed;
  final Color accent;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    if (isCurrent) {
      return Container(
        width: 18,
        height: 18,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          color: accent.withValues(alpha: 0.22),
        ),
        alignment: Alignment.center,
        child: Container(
          width: 10,
          height: 10,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: accent,
            border: Border.all(color: AppColors.white, width: 1.5),
          ),
        ),
      );
    }
    if (isPassed) {
      return Container(
        width: 16,
        height: 16,
        decoration: BoxDecoration(shape: BoxShape.circle, color: colors.green),
        alignment: Alignment.center,
        child: const Icon(
          Icons.check_rounded,
          size: 11,
          color: AppColors.white,
        ),
      );
    }
    return Container(
      width: 12,
      height: 12,
      decoration: BoxDecoration(
        shape: BoxShape.circle,
        color: colors.cardBackground,
        border: Border.all(
          color: colors.secondaryText.withValues(alpha: 0.35),
          width: 2,
        ),
      ),
    );
  }
}

class _RuleChip extends StatelessWidget {
  const _RuleChip({
    required this.icon,
    required this.label,
    required this.color,
    required this.fill,
  });

  final IconData icon;
  final String label;
  final Color color;
  final Color fill;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 7, vertical: 3.5),
      decoration: BoxDecoration(
        color: fill,
        borderRadius: BorderRadius.circular(8),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(icon, size: 12.5, color: color),
          const SizedBox(width: 3.5),
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontSize: 11.5,
                fontWeight: FontWeight.w600,
                color: color,
                fontFeatures: const [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Наглядная витрина наградной покраски в Гараже: реальный 3D-рендер машины
/// в этом цвете + название награды + статус (открыто / заблокировано).
class _GarageRewardTray extends StatelessWidget {
  const _GarageRewardTray({
    required this.paintId,
    required this.unlocked,
    required this.largeText,
  });

  final String paintId;
  final bool unlocked;
  final bool largeText;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final paintName = _capitalizeFirst(gamePaintName(paintId));
    final paintColor = Color(
      GameGarageService.ratingPaintHex[paintId] ?? colors.gold.toARGB32(),
    );

    final carPreview = SizedBox(
      width: 82,
      height: 46,
      child: Image.asset(
        'assets/game/garage/coupe-$paintId.webp',
        fit: BoxFit.contain,
        cacheWidth: 256,
        excludeFromSemantics: true,
        errorBuilder: (context, error, stackTrace) => Center(
          child: Container(
            width: 28,
            height: 28,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: paintColor,
            ),
          ),
        ),
      ),
    );

    final statusWidget = unlocked
        ? Container(
            padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 5),
            decoration: BoxDecoration(
              color: colors.green.withValues(alpha: isDark ? 0.20 : 0.14),
              borderRadius: BorderRadius.circular(999),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(Icons.check_rounded, size: 14, color: colors.green),
                const SizedBox(width: 3),
                Text(
                  appL10n.ratingLeagueRewardUnlocked,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w700,
                    color: colors.green,
                  ),
                ),
              ],
            ),
          )
        : Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              color: colors.cardBackground.withValues(
                alpha: isDark ? 0.7 : 0.9,
              ),
              shape: BoxShape.circle,
            ),
            alignment: Alignment.center,
            child: Icon(
              Icons.lock_outline_rounded,
              size: 16,
              color: colors.secondaryText,
            ),
          );

    return Container(
      padding: const EdgeInsets.fromLTRB(10, 8, 12, 8),
      decoration: BoxDecoration(
        color: unlocked
            ? colors.green.withValues(alpha: isDark ? 0.11 : 0.08)
            : colors.searchFieldFill,
        borderRadius: BorderRadius.circular(14),
      ),
      child: largeText
          ? Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    carPreview,
                    const Spacer(),
                    statusWidget,
                  ],
                ),
                const SizedBox(height: 6),
                Text(
                  appL10n.ratingLeagueGarageReward,
                  style: TextStyle(
                    fontSize: 11.5,
                    fontWeight: FontWeight.w500,
                    color: colors.secondaryText,
                  ),
                ),
                Text(
                  paintName,
                  style: TextStyle(
                    fontSize: 14.5,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                  ),
                ),
              ],
            )
          : Row(
              children: [
                carPreview,
                const SizedBox(width: 10),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        appL10n.ratingLeagueGarageReward,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 11.5,
                          fontWeight: FontWeight.w500,
                          color: colors.secondaryText,
                        ),
                      ),
                      const SizedBox(height: 1),
                      Text(
                        paintName,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: 14,
                          fontWeight: FontWeight.w700,
                          color: colors.primaryText,
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                statusWidget,
              ],
            ),
    );
  }
}

String _capitalizeFirst(String text) {
  if (text.isEmpty) return text;
  return text[0].toUpperCase() + text.substring(1);
}
