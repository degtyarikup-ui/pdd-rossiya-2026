import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';

/// "M:SS" until [at]; "0:00" when it has passed or is unknown.
String gameFuelCountdown(DateTime? at) {
  if (at == null) return '0:00';
  final left = at.difference(DateTime.now());
  if (left.isNegative) return '0:00';
  final m = left.inMinutes, s = left.inSeconds % 60;
  return '$m:${s.toString().padLeft(2, '0')}';
}

/// The finish flag in a red tinted circle, shown when the runs are used up.
class GameFuelEmptyIcon extends StatelessWidget {
  final double size;
  const GameFuelEmptyIcon({super.key, this.size = 40});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      width: size,
      height: size,
      decoration: BoxDecoration(
        color: colors.red.withValues(alpha: 0.12),
        shape: BoxShape.circle,
      ),
      child: Icon(
        Icons.sports_score_rounded,
        color: colors.red,
        size: size * 0.55,
      ),
    );
  }
}

/// The subscription offer pairs a lime action with the unlimited runs icon.
class GameFuelPremiumPitch extends StatelessWidget {
  final VoidCallback onBuyPremium;
  const GameFuelPremiumPitch({super.key, required this.onBuyPremium});

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Container(
      padding: const EdgeInsets.fromLTRB(14, 12, 14, 12),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [
            AppColors.premiumLime.withValues(alpha: 0.22),
            AppColors.premiumLime.withValues(alpha: 0.08),
          ],
        ),
        borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Text(
                '∞',
                style: TextStyle(
                  fontSize: 28,
                  height: 1,
                  fontWeight: FontWeight.w800,
                  color: colors.primaryText,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Text(
                  appL10n.gameFuelPremiumPitch,
                  style: TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 14,
                    height: 1.3,
                    fontWeight: FontWeight.w700,
                    color: colors.primaryText,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 10),
          ElevatedButton(
            onPressed: onBuyPremium,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.premiumLime,
              foregroundColor: AppColors.primaryText,
              elevation: 0,
              minimumSize: const Size.fromHeight(46),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(AppDimensions.radiusMedium),
              ),
            ),
            child: Text(
              appL10n.gameFuelBuyPremium,
              style: const TextStyle(
                fontFamily: 'Onest',
                fontSize: 15,
                fontWeight: FontWeight.w800,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Garage: the runs in stock in the same pill as the record («Заезды 2 из
/// 3», a steering wheel); a tap explains what a run is and when the next one
/// comes. It pulses when a run comes back while the garage is open.
class GameRunsPill extends StatefulWidget {
  final int runs;
  final int maxRuns;
  final bool unlimited;
  final VoidCallback? onTap;

  const GameRunsPill({
    super.key,
    required this.runs,
    required this.maxRuns,
    required this.unlimited,
    this.onTap,
  });

  @override
  State<GameRunsPill> createState() => _GameRunsPillState();
}

class _GameRunsPillState extends State<GameRunsPill>
    with SingleTickerProviderStateMixin {
  late final AnimationController _pulse = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 700),
  );
  late final Animation<double> _scale = TweenSequence<double>([
    TweenSequenceItem(
      tween: Tween(
        begin: 1.0,
        end: 1.22,
      ).chain(CurveTween(curve: Curves.easeOut)),
      weight: 35,
    ),
    TweenSequenceItem(
      tween: Tween(
        begin: 1.22,
        end: 1.0,
      ).chain(CurveTween(curve: Curves.elasticOut)),
      weight: 65,
    ),
  ]).animate(_pulse);

  @override
  void didUpdateWidget(covariant GameRunsPill oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!widget.unlimited && widget.runs > oldWidget.runs) {
      _pulse.forward(from: 0);
    }
  }

  @override
  void dispose() {
    _pulse.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final empty = !widget.unlimited && widget.runs <= 0;
    // The garage pill is dark over the scene in both app themes.
    final ink = empty ? colors.red : AppColors.white;
    final text = widget.unlimited
        ? appL10n.gameRunsUnlimitedPill
        : appL10n.gameRunsPill(widget.runs, widget.maxRuns);
    return Semantics(
      button: widget.onTap != null,
      label: text,
      child: ScaleTransition(
        scale: _scale,
        child: Material(
          color: AppThemeColors.dark.cardBackground,
          borderRadius: BorderRadius.circular(90),
          clipBehavior: Clip.antiAlias,
          child: InkWell(
            key: const ValueKey('lobby-runs'),
            onTap: widget.onTap,
            // The record pill's measures: same height and type.
            child: Padding(
              padding: const EdgeInsets.fromLTRB(9, 7, 11, 7),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  SvgPicture.asset(
                    'assets/icons/game/hud_wheel.svg',
                    width: 14,
                    height: 14,
                    colorFilter: ColorFilter.mode(ink, BlendMode.srcIn),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    text,
                    style: TextStyle(
                      fontFamily: 'Onest',
                      fontSize: 13,
                      fontWeight: FontWeight.w700,
                      color: ink,
                      height: 1,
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

/// No run left: a full-width premium button shows the live countdown
/// until the next run and opens the paywall when tapped.
class GameRunsWaitBar extends StatefulWidget {
  final DateTime? refillAt;
  final VoidCallback onBuyPremium;

  /// Called once when the countdown reaches zero.
  final VoidCallback? onRefilled;

  const GameRunsWaitBar({
    super.key,
    required this.refillAt,
    required this.onBuyPremium,
    this.onRefilled,
  });

  @override
  State<GameRunsWaitBar> createState() => _GameRunsWaitBarState();
}

class _GameRunsWaitBarState extends State<GameRunsWaitBar> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (!mounted) return;
      final at = widget.refillAt;
      if (at == null || !DateTime.now().isBefore(at)) {
        _timer?.cancel();
        widget.onRefilled?.call();
      }
      setState(() {});
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final radius = BorderRadius.circular(AppDimensions.radiusLarge);
    final text = appL10n.gameRunsNextIn(gameFuelCountdown(widget.refillAt));
    return Semantics(
      button: true,
      label: text,
      hint: appL10n.gameRunsGetPremium,
      child: Material(
        color: AppColors.premiumLime,
        borderRadius: radius,
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          key: const ValueKey('lobby-runs-wait'),
          onTap: widget.onBuyPremium,
          child: SizedBox(
            width: double.infinity,
            height: 56,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 12),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(
                    Icons.schedule_rounded,
                    size: 20,
                    color: AppColors.primaryText,
                  ),
                  const SizedBox(width: 8),
                  Flexible(
                    child: FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        text,
                        style: const TextStyle(
                          fontFamily: 'Onest',
                          fontSize: 16,
                          fontWeight: FontWeight.w700,
                          color: AppColors.primaryText,
                        ),
                      ),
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

/// What a run is, how many are in stock and when the next one comes (a
/// live countdown), with the way to unlimited runs.
Future<void> showGameRunsSheet(
  BuildContext context, {
  required int maxRuns,
  required int questions,
  required int refillMinutes,
  required bool unlimited,
  required int Function() runs,
  required DateTime? Function() nextRefillAt,
  VoidCallback? onBuyPremium,
}) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => SingleChildScrollView(
      child: GameRunsSheet(
        maxRuns: maxRuns,
        questions: questions,
        refillMinutes: refillMinutes,
        unlimited: unlimited,
        runs: runs,
        nextRefillAt: nextRefillAt,
        onBuyPremium: onBuyPremium,
      ),
    ).withScrollFade(backgroundColor: AppColors.of(context).cardBackground),
  );
}

/// The body of [showGameRunsSheet].
class GameRunsSheet extends StatefulWidget {
  final int maxRuns;
  final int questions;
  final int refillMinutes;
  final bool unlimited;
  final int Function() runs;
  final DateTime? Function() nextRefillAt;
  final VoidCallback? onBuyPremium;

  const GameRunsSheet({
    super.key,
    required this.maxRuns,
    required this.questions,
    required this.refillMinutes,
    required this.unlimited,
    required this.runs,
    required this.nextRefillAt,
    this.onBuyPremium,
  });

  @override
  State<GameRunsSheet> createState() => GameRunsSheetState();
}

class GameRunsSheetState extends State<GameRunsSheet> {
  Timer? _timer;

  @override
  void initState() {
    super.initState();
    if (!widget.unlimited) {
      _timer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) setState(() {});
      });
    }
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final runs = widget.unlimited ? widget.maxRuns : widget.runs();
    final full = widget.unlimited || runs >= widget.maxRuns;
    final interval = Duration(minutes: widget.refillMinutes);
    final next = widget.nextRefillAt();
    final now = DateTime.now();
    const tabular = [FontFeature.tabularFigures()];

    // Spent runs return together, so every empty tile shares one countdown.
    Widget tile(int i) {
      final radius = BorderRadius.circular(AppDimensions.radiusMedium);
      if (widget.unlimited || i < runs) {
        return Container(
          decoration: BoxDecoration(
            color: colors.accentSurface10,
            borderRadius: radius,
          ),
          padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              widget.unlimited
                  ? Icon(
                      Icons.all_inclusive_rounded,
                      size: 26,
                      color: colors.accent,
                    )
                  : SvgPicture.asset(
                      'assets/icons/game/hud_wheel.svg',
                      width: 26,
                      height: 26,
                      colorFilter: ColorFilter.mode(
                        colors.accent,
                        BlendMode.srcIn,
                      ),
                    ),
              const SizedBox(height: 6),
              Text(
                appL10n.gameRunsReady,
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontFamily: 'Onest',
                  fontSize: 12,
                  fontWeight: FontWeight.w700,
                  color: colors.accent,
                ),
              ),
            ],
          ),
        );
      }
      final at = next;
      final left = at == null ? Duration.zero : at.difference(now);
      final progress = at != null && !left.isNegative
          ? (1 - left.inMilliseconds / interval.inMilliseconds).clamp(0.0, 1.0)
          : 0.0;
      return ClipRRect(
        borderRadius: radius,
        child: Stack(
          fit: StackFit.expand,
          children: [
            ColoredBox(color: colors.background),
            FractionallySizedBox(
              alignment: Alignment.centerLeft,
              widthFactor: progress,
              child: ColoredBox(color: colors.accent.withValues(alpha: 0.16)),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 4, vertical: 8),
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  // One line whatever the text size: «14:32», never «14:» over «32».
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      gameFuelCountdown(at),
                      maxLines: 1,
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontFamily: 'Onest',
                        fontSize: 18,
                        fontWeight: FontWeight.w800,
                        fontFeatures: tabular,
                        color: colors.accent,
                      ),
                    ),
                  ),
                  const SizedBox(height: 2),
                  Text(
                    appL10n.gameRunsUntil,
                    textAlign: TextAlign.center,
                    style: TextStyle(
                      fontFamily: 'Onest',
                      fontSize: 11,
                      fontWeight: FontWeight.w600,
                      color: colors.secondaryText,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      );
    }

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              widget.unlimited
                  ? appL10n.gameRunsUnlimitedPill
                  : appL10n.gameRunsPill(runs, widget.maxRuns),
              style: TextStyle(
                fontFamily: 'Onest',
                fontSize: 20,
                fontWeight: FontWeight.w700,
                color: colors.primaryText,
              ),
            ),
            const SizedBox(height: 14),
            // Tiles of one height, taller when the system text is large.
            ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 76),
              child: IntrinsicHeight(
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    for (var i = 0; i < widget.maxRuns; i++) ...[
                      if (i > 0) const SizedBox(width: 8),
                      Expanded(child: tile(i)),
                    ],
                  ],
                ),
              ),
            ),
            const SizedBox(height: 14),
            Text(
              appL10n.gameRunsExplain(
                widget.questions,
                widget.maxRuns,
                widget.refillMinutes,
              ),
              style: TextStyle(
                fontFamily: 'Onest',
                fontSize: 14,
                height: 1.4,
                color: colors.secondaryText,
              ),
            ),
            // The countdowns live in the tiles; a line only for a full stock
            // or premium.
            if (full) ...[
              const SizedBox(height: 14),
              Row(
                children: [
                  Icon(
                    widget.unlimited
                        ? Icons.all_inclusive_rounded
                        : Icons.check_circle_rounded,
                    size: 20,
                    color: widget.unlimited ? colors.primaryText : colors.green,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      widget.unlimited
                          ? appL10n.gameRunsPremium
                          : appL10n.gameRunsFull,
                      style: TextStyle(
                        fontFamily: 'Onest',
                        fontSize: 15,
                        fontWeight: FontWeight.w700,
                        color: widget.unlimited
                            ? colors.primaryText
                            : colors.green,
                      ),
                    ),
                  ),
                ],
              ),
            ],
            if (!widget.unlimited && widget.onBuyPremium != null) ...[
              const SizedBox(height: 16),
              ElevatedButton.icon(
                onPressed: () {
                  Navigator.of(context).pop();
                  widget.onBuyPremium!();
                },
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.premiumLime,
                  foregroundColor: AppColors.primaryText,
                  elevation: 0,
                  minimumSize: const Size.fromHeight(48),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(
                      AppDimensions.radiusMedium,
                    ),
                  ),
                ),
                icon: const Icon(Icons.all_inclusive_rounded, size: 20),
                label: Text(
                  appL10n.gameRunsGetPremium,
                  style: const TextStyle(
                    fontFamily: 'Onest',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
