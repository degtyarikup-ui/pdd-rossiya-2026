import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show SystemUiOverlayStyle;
import 'package:intl/intl.dart';
import 'package:pdd_app/core/constants/app_dimensions.dart';
import 'package:pdd_app/presentation/widgets/app_scroll_fade.dart';
import 'package:pdd_app/presentation/widgets/premium_badge.dart';
import 'package:pdd_app/presentation/widgets/app_chrome_icon_button.dart';
import 'package:pdd_app/core/constants/app_colors.dart';
import 'package:pdd_app/core/utils/haptic_feedback.dart';
import 'package:pdd_app/data/services/game_garage_service.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_app/presentation/widgets/league_badge.dart';
import 'package:pdd_app/presentation/widgets/premium_paywall_sheet.dart';

/// Every model the engine can build (used to validate ids from the bridge).
String gameCarName(String id) => switch (id) {
  'sedan' => appL10n.gameCarSedan,
  'coupe' => appL10n.gameCarCoupe,
  'wagon' => appL10n.gameCarWagon,
  'suv' => appL10n.gameCarSuv,
  'pickup' => appL10n.gameCarPickup,
  'mini' => appL10n.gameCarMini,
  'cyber' => appL10n.gameCarCyber,
  _ => appL10n.gameCarHatch,
};

String gamePaintName(String paint) =>
    switch (GameGarageService.normalizePaint(paint)) {
      'blue' => appL10n.gamePaintBlue,
      'green' => appL10n.gamePaintGreen,
      'white' => appL10n.gamePaintWhite,
      'black' => appL10n.gamePaintBlack,
      'yellow' => appL10n.gamePaintYellow,
      'pink' => appL10n.gamePaintPink,
      GameGarageService.leopard => appL10n.gamePaintLeopard,
      'gold_metallic' => appL10n.gamePaintGoldMetallic,
      'carbon' => appL10n.gamePaintCarbon,
      'ruby' => appL10n.gamePaintRuby,
      _ => appL10n.gamePaintRed,
    };

/// One palette shared by the garage, game bridge, and ownership service.
final gamePaintColors = {
  for (final entry in GameGarageService.paintHex.entries)
    entry.key: Color(entry.value),
  for (final entry in GameGarageService.ratingPaintHex.entries)
    entry.key: Color(entry.value),
};

String gameRewardName(GameGarageReward reward) => reward.isModel
    ? appL10n.gameAchievementModel(gameCarName(reward.model!))
    : appL10n.gameAchievementPaint(gamePaintName(reward.paint!));

/// Replaces any active or queued garage SnackBar immediately so repeated taps
/// switch hints right away instead of queuing up over time.
void _showGarageSnackBar(
  BuildContext context,
  String message, {
  Duration duration = const Duration(seconds: 4),
}) {
  ScaffoldMessenger.maybeOf(context)
    ?..clearSnackBars()
    ..removeCurrentSnackBar()
    ..showSnackBar(SnackBar(content: Text(message), duration: duration));
}

Future<bool?> showGaragePaywall(BuildContext context, String id) =>
    PremiumPaywallSheet.show(
      context,
      lockedFeature: appL10n.gamesGaragePaywallCar(gameCarName(id)),
      source: 'game_garage',
    );

double gameAchievementFraction(GameGarageService garage) {
  final next = garage.nextReward;
  if (next == null) return 1;
  var previous = 0;
  for (final reward in GameGarageService.rewards) {
    if (reward.threshold >= next.threshold) break;
    previous = reward.threshold;
  }
  return ((garage.correctTotal - previous) / (next.threshold - previous))
      .clamp(0, 1)
      .toDouble();
}

/// Renders a car preview through the engine;
/// returns a PNG data URL or an empty string.
typedef GameThumbnailLoader = Future<String> Function(String id, String paint);

/// The collection and paint picker use the same catalogue as the Godot launch.
class GameGarage extends StatefulWidget {
  const GameGarage({
    super.key,
    required this.selected,
    this.modelPaints = const {},
    required this.models,
    required this.paints,
    required this.correctTotal,
    required this.mileageMm,
    required this.onSelect,
    this.onLockedCar,
  });

  final GameCar selected;
  final Map<String, String> modelPaints;
  final List<String> models, paints;
  final int correctTotal;
  final Map<String, int> mileageMm;
  final Future<bool> Function(GameCar) onSelect;
  final Future<GameGarageSelection?> Function(String id)? onLockedCar;

  @override
  State<GameGarage> createState() => _GameGarageState();
}

enum _GaragePreview { actual, newcomer, premium, earned }

class _GameGarageState extends State<GameGarage> {
  late GameCar _selected = widget.selected;
  late final Map<String, String> _modelPaints = {
    ...widget.modelPaints,
    widget.selected.id: widget.selected.paint,
  };
  final Map<String, String> _previewPaints = {};
  GameCar _previewSelected = GameGarageService.starter;
  _GaragePreview _preview = _GaragePreview.actual;
  bool _purchasedPremium = false;
  bool _openingPaywall = false;

  bool get _isPreview => _preview != _GaragePreview.actual;
  GameCar get _car => _isPreview ? _previewSelected : _selected;

  GameCar _paintedCar(String id) => GameCar(
    id,
    (_isPreview ? _previewPaints : _modelPaints)[id] ??
        GameGarageService.starter.paint,
  );
  List<String> get _models => switch (_preview) {
    _GaragePreview.actual =>
      _purchasedPremium ? GameGarageService.vehicleIds : widget.models,
    _GaragePreview.newcomer => [GameGarageService.starter.id],
    _GaragePreview.premium => GameGarageService.vehicleIds,
    _GaragePreview.earned => GameGarageService.models,
  };
  List<String> get _paints => switch (_preview) {
    _GaragePreview.actual =>
      _purchasedPremium ? GameGarageService.allPaints : widget.paints,
    _GaragePreview.newcomer => [GameGarageService.starter.paint],
    _GaragePreview.premium => GameGarageService.allPaints,
    _GaragePreview.earned => GameGarageService.paints,
  };
  int get _correctTotal => switch (_preview) {
    _GaragePreview.actual => widget.correctTotal,
    _GaragePreview.earned => GameGarageService.rewards.last.threshold,
    _ => 0,
  };

  int _mileageOf(String id) => _isPreview ? 0 : widget.mileageMm[id] ?? 0;

  Future<void> _openCar(String id) async {
    if (_openingPaywall) return;
    HapticFeedbackHelper.select();
    final previewing = _isPreview;
    final unlock = widget.onLockedCar;
    if (!previewing && !_models.contains(id) && unlock != null) {
      _openingPaywall = true;
      try {
        final selection = await unlock(id);
        if (!mounted || selection == null) return;
        setState(() {
          _purchasedPremium = true;
          _modelPaints.addAll(selection.modelPaints);
          _selected = selection.car;
        });
      } catch (_) {
        if (mounted) {
          _showGarageSnackBar(context, appL10n.gamesGarageLoadFailed);
        }
        return;
      } finally {
        _openingPaywall = false;
      }
    }
    final selected = await Navigator.of(context).push<GameCar>(
      MaterialPageRoute(
        builder: (_) => _GarageCarDetail(
          car: _paintedCar(id),
          unlocked: _models.contains(id),
          paints: _paints,
          correctTotal: _correctTotal,
          mileageMm: _mileageOf(id),
          onSelect: previewing ? (_) async => true : widget.onSelect,
        ),
      ),
    );
    if (!mounted || selected == null) return;
    setState(() {
      if (previewing) {
        _previewSelected = selected;
        _previewPaints[selected.id] = selected.paint;
      } else {
        _selected = selected;
        _modelPaints[selected.id] = selected.paint;
      }
    });
  }

  Widget _previewMenu() {
    final options = {
      _GaragePreview.actual: appL10n.gamesGaragePreviewActual,
      _GaragePreview.newcomer: appL10n.gamesGaragePreviewNew,
      _GaragePreview.premium: appL10n.gamesPremiumBadge,
      _GaragePreview.earned: appL10n.gamesGaragePreviewEarned,
    };
    final colors = AppColors.of(context);
    return PopupMenuButton<_GaragePreview>(
      key: const ValueKey('garage-preview-menu'),
      tooltip: appL10n.gamesGaragePreview,
      icon: Icon(Icons.tune_rounded, color: _isPreview ? colors.accent : null),
      onSelected: (value) => setState(() {
        _preview = value;
        _previewSelected = GameGarageService.starter;
        _previewPaints.clear();
      }),
      itemBuilder: (_) => [
        for (final option in options.entries)
          CheckedPopupMenuItem(
            value: option.key,
            checked: _preview == option.key,
            child: Text(option.value),
          ),
        const PopupMenuDivider(),
        PopupMenuItem(
          enabled: false,
          child: Text(
            appL10n.gamesGarageDebugAnswers(widget.correctTotal),
            style: TextStyle(color: colors.secondaryText, fontSize: 12),
          ),
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    // Ordinary models appear in unlock order, followed by the Premium pair.
    final ids = GameGarageService.catalogModels;
    final owned = _models;
    return _GaragePage(
      title: appL10n.gamesGarageTitle,
      action: const bool.fromEnvironment('GAME_DEBUG') ? _previewMenu() : null,
      children: [
        LayoutBuilder(
          builder: (context, constraints) {
            const gap = AppDimensions.spacingM;
            final scale = MediaQuery.textScalerOf(context).scale(16) / 16;
            final minimumWidth = 144 * scale.clamp(1.0, 1.65);
            final columns =
                ((constraints.maxWidth + gap) / (minimumWidth + gap))
                    .floor()
                    .clamp(1, 3);
            final width =
                (constraints.maxWidth - (columns - 1) * gap) / columns;
            return Wrap(
              spacing: gap,
              runSpacing: gap,
              children: [
                for (final id in ids)
                  SizedBox(
                    width: width,
                    height: width * .86,
                    child: _GarageCarCard(
                      key: ValueKey('garage-car-$id'),
                      car: _paintedCar(id),
                      unlocked: owned.contains(id),
                      selected: id == _car.id,
                      correctTotal: _correctTotal,
                      mileageMm: _mileageOf(id),
                      onTap: () => _openCar(id),
                    ),
                  ),
              ],
            );
          },
        ),
      ],
    );
  }
}

class _GaragePage extends StatelessWidget {
  const _GaragePage({required this.title, required this.children, this.action});

  final String title;
  final List<Widget> children;
  final Widget? action;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    return Scaffold(
      backgroundColor: colors.background,
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 800),
            child: Padding(
              padding: const EdgeInsets.fromLTRB(
                AppDimensions.screenPadding,
                AppDimensions.screenPadding,
                AppDimensions.screenPadding,
                0,
              ),
              child: AppHeaderColumn(
                children: [
                  _GarageHeader(title: title, action: action),
                  const SizedBox(height: AppDimensions.spacingL),
                  Expanded(
                    child: ListView(
                      padding: const EdgeInsets.only(
                        top: AppScrollFade.headerInset,
                        bottom: AppDimensions.screenPadding,
                      ),
                      children: children,
                    ).withScrollFade(underHeader: true),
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

class _GarageHeader extends StatelessWidget {
  const _GarageHeader({
    required this.title,
    this.action,
    this.onArtwork = false,
    this.titleColor,
  });

  final String title;
  final Widget? action;
  final bool onArtwork;
  final Color? titleColor;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final ink = onArtwork ? AppColors.white : colors.primaryText;
    return Row(
      children: [
        Tooltip(
          message: appL10n.back,
          child: AppChromeIconButton(
            icon: Icons.arrow_back_rounded,
            onTap: () => Navigator.maybePop(context),
            backgroundColor: onArtwork ? _GarageBadge.background : null,
            iconColor: ink,
          ),
        ),
        const SizedBox(width: AppDimensions.spacingM),
        Expanded(
          child: Text(
            title,
            style: TextStyle(
              color: titleColor ?? ink,
              fontSize: 26,
              fontWeight: FontWeight.w700,
            ),
          ),
        ),
        if (action != null) ...[
          const SizedBox(width: AppDimensions.spacingS),
          action!,
        ],
      ],
    );
  }
}

Color _garageTitleInk(BuildContext context, {required bool locked}) =>
    locked && Theme.of(context).brightness == Brightness.light
    ? AppColors.black
    : AppColors.white;

GameGarageReward? _modelReward(String id) {
  for (final reward in GameGarageService.rewards) {
    if (reward.model == id) return reward;
  }
  return null;
}

String _odometer(BuildContext context, int millimeters) {
  final format = NumberFormat.decimalPattern(
    Localizations.localeOf(context).toLanguageTag(),
  )..maximumFractionDigits = 3;
  final km = millimeters / 1000000;
  return '${millimeters > 0 && millimeters < 1000 ? '<${format.format(.001)}' : format.format(km)} ${appL10n.gameKilometers}';
}

class _GarageBadge extends StatelessWidget {
  const _GarageBadge(this.label) : outlined = true;
  const _GarageBadge.mileage(this.label) : outlined = false;

  static const background = Color(0xD9162034);

  final String label;
  final bool outlined;

  @override
  Widget build(BuildContext context) => DecoratedBox(
    decoration: BoxDecoration(
      color: background,
      borderRadius: BorderRadius.circular(7),
      border: outlined ? Border.all(color: const Color(0x35FFFFFF)) : null,
    ),
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      child: Text(
        label,
        style: TextStyle(
          color: AppColors.white,
          fontSize: 12,
          fontWeight: FontWeight.w700,
          fontFeatures: const [FontFeature.tabularFigures()],
        ),
      ),
    ),
  );
}

class _GarageCarCard extends StatelessWidget {
  const _GarageCarCard({
    super.key,
    required this.car,
    required this.unlocked,
    required this.selected,
    required this.correctTotal,
    required this.mileageMm,
    required this.onTap,
  });

  final GameCar car;
  final bool unlocked, selected;
  final int correctTotal, mileageMm;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final reward = _modelReward(car.id);
    final name = gameCarName(car.id);
    final premium = !unlocked && reward == null;
    final detail = unlocked
        ? _odometer(context, mileageMm)
        : reward == null
        ? appL10n.gamesPremiumBadge
        : appL10n.gameAchievementCount(
            correctTotal.clamp(0, reward.threshold),
            reward.threshold,
          );
    return Semantics(
      button: true,
      onTap: onTap,
      selected: selected,
      label: unlocked
          ? '$name, ${appL10n.gamesGarageOdometer(detail)}'
          : '$name, ${appL10n.gamesGarageLocked}, $detail',
      child: Material(
        clipBehavior: Clip.antiAlias,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(AppDimensions.cardRadius),
          side: BorderSide(
            color: selected ? AppColors.accent : const Color(0x44FFFFFF),
            width: selected ? 2 : 1,
          ),
        ),
        child: InkWell(
          onTap: onTap,
          excludeFromSemantics: true,
          child: ExcludeSemantics(
            child: Stack(
              fit: StackFit.expand,
              children: [
                _GarageCarArt(car: car, locked: !unlocked),
                Positioned(
                  left: 9,
                  right: 9,
                  top: 9,
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Flexible(
                        child: FittedBox(
                          fit: BoxFit.scaleDown,
                          alignment: Alignment.centerLeft,
                          child: unlocked
                              ? _GarageBadge.mileage(detail)
                              : premium
                              ? const PremiumBadge.locked()
                              : _GarageBadge(detail),
                        ),
                      ),
                      if ((!unlocked && !premium) || selected) ...[
                        const SizedBox(width: 6),
                        DecoratedBox(
                          decoration: BoxDecoration(
                            color: selected
                                ? AppColors.accent
                                : _GarageBadge.background,
                            shape: BoxShape.circle,
                            border: Border.all(color: const Color(0x35FFFFFF)),
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(6),
                            child: Icon(
                              selected
                                  ? Icons.check_rounded
                                  : Icons.lock_rounded,
                              color: AppColors.white,
                              size: 15,
                            ),
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                Positioned(
                  left: 8,
                  right: 8,
                  bottom: 10,
                  child: Text(
                    name,
                    textAlign: TextAlign.center,
                    maxLines: 2,
                    style: TextStyle(
                      color: _garageTitleInk(context, locked: !unlocked),
                      fontSize: 16,
                      fontWeight: FontWeight.w800,
                      height: 1.12,
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

enum _GarageLivery {
  hatch(0xFFFF7C58, 0xFFB13624),
  sedan(0xFF588CFD, 0xFF1C4C9F),
  wagon(0xFF91C752, 0xFF386419),
  coupe(0xFFAE78F8, 0xFF63399E),
  suv(0xFFFFBF56, 0xFF9B520E),
  pickup(0xFF41CEBD, 0xFF0D736A),
  mini(0xFFFA80BD, 0xFF9B3069),
  cyber(0xFF90A8CF, 0xFF375477);

  const _GarageLivery(this.light, this.dark);

  final int light, dark;
}

class _GarageCarArt extends StatelessWidget {
  const _GarageCarArt({required this.car, this.locked = false});

  final GameCar car;
  final bool locked;

  @override
  Widget build(BuildContext context) => Stack(
    fit: StackFit.expand,
    children: [
      _GarageBackdrop(car: car, locked: locked),
      Center(
        child: FractionallySizedBox(
          widthFactor: 1,
          heightFactor: .82,
          child: _GarageCarImage(car: car, locked: locked),
        ),
      ),
    ],
  );
}

class _GarageBackdrop extends StatelessWidget {
  const _GarageBackdrop({
    super.key,
    required this.car,
    required this.locked,
    this.fullScreen = false,
  });

  final GameCar car;
  final bool locked, fullScreen;

  @override
  Widget build(BuildContext context) {
    final livery = _GarageLivery.values.byName(car.id);
    final colors = AppColors.of(context);
    final paint = gamePaintColors[car.paint]!;
    final tint = Color.lerp(paint, AppColors.white, .24)!;
    Color surface(Color color) =>
        fullScreen ? Color.lerp(color, const Color(0xFF151A29), .44)! : color;
    return Stack(
      fit: StackFit.expand,
      children: [
        Ink(
          decoration: BoxDecoration(
            color: locked
                ? surface(
                    Color.lerp(
                      colors.cardBackground,
                      colors.secondaryText,
                      .28,
                    )!,
                  )
                : null,
            gradient: locked
                ? null
                : LinearGradient(
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                    colors: [
                      surface(Color.lerp(Color(livery.light), tint, .64)!),
                      surface(Color.lerp(Color(livery.dark), paint, .45)!),
                    ],
                  ),
          ),
        ),
        if (!locked)
          fullScreen
              ? _GaragePatternMotion(livery: livery)
              : CustomPaint(painter: _GaragePattern(livery, cover: false)),
      ],
    );
  }
}

class _GarageCarImage extends StatelessWidget {
  const _GarageCarImage({
    required this.car,
    required this.locked,
    this.fullSize = false,
  });

  final GameCar car;
  final bool locked, fullSize;

  @override
  Widget build(BuildContext context) => Image.asset(
    _garagePreviewAsset(car.id, locked ? 'red' : car.paint),
    fit: BoxFit.contain,
    cacheWidth: fullSize ? null : 480,
    excludeFromSemantics: true,
    gaplessPlayback: true,
    color: locked ? AppColors.black : null,
    colorBlendMode: BlendMode.srcIn,
  );
}

String _garagePreviewAsset(String id, String paint) =>
    'assets/game/garage/$id-$paint.webp';

class _GaragePatternMotion extends StatefulWidget {
  const _GaragePatternMotion({required this.livery});

  final _GarageLivery livery;

  @override
  State<_GaragePatternMotion> createState() => _GaragePatternMotionState();
}

class _GaragePatternMotionState extends State<_GaragePatternMotion>
    with SingleTickerProviderStateMixin {
  late final _motion = AnimationController(
    vsync: this,
    duration: const Duration(seconds: 16),
  );

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _motion.reset();
    } else if (!_motion.isAnimating) {
      _motion.repeat();
    }
  }

  @override
  void dispose() {
    _motion.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: CustomPaint(
      painter: _GaragePattern(
        widget.livery,
        cover: true,
        motion: MediaQuery.disableAnimationsOf(context) ? null : _motion,
      ),
    ),
  );
}

class _GaragePattern extends CustomPainter {
  _GaragePattern(this.livery, {required this.cover, this.motion})
    : super(repaint: motion);

  final _GarageLivery livery;
  final bool cover;
  final Animation<double>? motion;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.save();
    canvas.clipRect(Offset.zero & size);
    final scaleX = size.width / 160;
    final scaleY = size.height / 136;
    if (cover) {
      final scale = math.max(scaleX, scaleY);
      canvas.translate(
        (size.width - 160 * scale) / 2,
        (size.height - 136 * scale) / 2,
      );
      canvas.scale(scale);
    } else {
      canvas.scale(scaleX, scaleY);
    }
    final light = Paint()..color = const Color(0x2AFFF7DF);
    final dark = Paint()..color = const Color(0x180B1020);
    final stroke = Paint()
      ..color = const Color(0x3AFFF7DF)
      ..style = PaintingStyle.stroke
      ..strokeJoin = StrokeJoin.round
      ..strokeWidth = 1.4;
    final progress = motion?.value ?? 0.0;
    final phase = progress * 2 * math.pi;
    final drift = math.sin(phase);
    switch (livery) {
      case _GarageLivery.hatch:
        canvas.translate(10 * drift, 0);
        for (var x = -108.0; x < 190; x += 30) {
          canvas.drawPath(
            Path()
              ..moveTo(x + 84, 0)
              ..lineTo(x + 99, 0)
              ..lineTo(x + 15, 136)
              ..lineTo(x, 136)
              ..close(),
            x > 50 ? light : dark,
          );
        }
      case _GarageLivery.sedan:
        canvas.translate(7 * drift, 4 * (1 - math.cos(phase)));
        for (var row = -1; row < 10; row++) {
          for (var column = -1; column < 12; column++) {
            if ((row + column).isEven) {
              canvas.drawRect(
                Rect.fromLTWH(column * 16.0 - 8, row * 16.0, 16, 16),
                row + column < 6 || row + column > 12 ? light : dark,
              );
            }
          }
        }
      case _GarageLivery.wagon:
        canvas.translate(9 * drift, 3 * (1 - math.cos(phase)));
        for (var x = -50.0; x < 225; x += 24) {
          canvas.drawPath(
            Path()
              ..moveTo(x - 49, -18)
              ..lineTo(x + 22, 68)
              ..lineTo(x - 49, 154),
            stroke,
          );
        }
      case _GarageLivery.coupe:
        const center = Offset(79, 80);
        for (var i = 0; i < 14; i++) {
          final angle = i * math.pi / 7 + .14 * drift;
          canvas.drawPath(
            Path()
              ..moveTo(center.dx, center.dy)
              ..lineTo(
                center.dx + 170 * math.cos(angle),
                center.dy + 170 * math.sin(angle),
              )
              ..lineTo(
                center.dx + 170 * math.cos(angle + .19),
                center.dy + 170 * math.sin(angle + .19),
              )
              ..close(),
            i.isEven ? light : dark,
          );
        }
      case _GarageLivery.suv:
        const center = Offset(103, 54);
        for (var r = 14.0; r < 170; r += 13) {
          final radius = r * (1 + .045 * drift);
          canvas.drawRRect(
            RRect.fromRectAndRadius(
              Rect.fromCenter(
                center: center,
                width: radius * 2.05,
                height: radius * 1.55,
              ),
              Radius.circular(radius * .52),
            ),
            stroke,
          );
        }
      case _GarageLivery.pickup:
        canvas.translate(3 * (1 - math.cos(phase)), 7 * drift);
        for (var row = -1; row < 9; row++) {
          for (var column = -1; column < 8; column++) {
            final x = column * 24.0 + (row.isEven ? -5 : 7);
            final y = row * 20.0;
            final hexagon = Path()..moveTo(x, y - 12);
            for (var point = 1; point < 6; point++) {
              final angle = point * math.pi / 3;
              hexagon.lineTo(
                x + 12 * math.sin(angle),
                y - 12 * math.cos(angle),
              );
            }
            canvas.drawPath(hexagon..close(), column.isEven ? light : dark);
          }
        }
      case _GarageLivery.mini:
        for (var row = 0; row < 8; row++) {
          for (var column = 0; column < 9; column++) {
            final dot = Offset(
              column * 20.0 + (row.isEven ? 0 : 10),
              row * 18.0,
            );
            final radius = (row + column) % 3 == 0 ? 4.8 : 2.4;
            final pulse = motion == null
                ? 0.0
                : .85 * math.sin(phase - row * .65 - column * .3);
            canvas.drawCircle(dot, radius + pulse, light);
          }
        }
      case _GarageLivery.cyber:
        final pulse = Paint();
        for (var y = 8.0; y < 151; y += 13) {
          final x = 35 + (y % 35);
          canvas.drawPath(
            Path()
              ..moveTo(-10, y)
              ..lineTo(x, y)
              ..lineTo(x + 33, y - 33)
              ..lineTo(156, y - 33),
            stroke,
          );
          canvas.drawCircle(Offset(x, y), 2.5, light);
          canvas.drawCircle(Offset(156, y - 33), 2.5, light);
          if (motion != null) {
            final signal = (progress + y / 151) % 1;
            pulse.color = const Color(
              0xFFFFF7DF,
            ).withValues(alpha: .34 * math.sin(signal * math.pi));
            canvas.drawCircle(
              Offset(x + 33 + (123 - x) * signal, y - 33),
              2.1,
              pulse,
            );
          }
        }
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(covariant _GaragePattern oldDelegate) =>
      oldDelegate.livery != livery ||
      oldDelegate.cover != cover ||
      oldDelegate.motion != motion;
}

class _LeopardSwatch extends CustomPainter {
  const _LeopardSwatch();

  @override
  void paint(Canvas canvas, Size size) {
    final ink = Paint()..color = const Color(0xFF2B1A17);
    for (final (x, y) in const [
      (.27, .28),
      (.69, .24),
      (.52, .48),
      (.27, .69),
      (.74, .68),
    ]) {
      canvas.drawCircle(
        Offset(x * size.width, y * size.height),
        size.width * .09,
        ink,
      );
    }
  }

  @override
  bool shouldRepaint(covariant _LeopardSwatch oldDelegate) => false;
}

class _GarageCarDetail extends StatefulWidget {
  const _GarageCarDetail({
    required this.car,
    required this.unlocked,
    required this.paints,
    required this.correctTotal,
    required this.mileageMm,
    required this.onSelect,
  });

  final GameCar car;
  final bool unlocked;
  final List<String> paints;
  final int correctTotal, mileageMm;
  final Future<bool> Function(GameCar) onSelect;

  @override
  State<_GarageCarDetail> createState() => _GarageCarDetailState();
}

class _GarageCarDetailState extends State<_GarageCarDetail> {
  late String _paint = widget.car.paint;
  bool _saving = false;

  Future<void> _select(GameCar car) async {
    if (_saving) return;
    setState(() => _saving = true);
    final saved = await widget.onSelect(car);
    if (!mounted) return;
    if (saved) {
      HapticFeedbackHelper.confirm();
      Navigator.pop(context, car);
    } else {
      setState(() => _saving = false);
      _showGarageSnackBar(context, appL10n.gamesGarageSaveFailed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final car = GameCar(widget.car.id, _paint);
    final distance = _odometer(context, widget.mileageMm);
    final ink = _garageTitleInk(context, locked: !widget.unlocked);
    final artwork = Transform.scale(
      scale: 1.18,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 580),
        child: AspectRatio(
          key: const ValueKey('garage-detail-car'),
          aspectRatio: 960 / 528,
          child: _GarageCarImage(
            car: car,
            locked: !widget.unlocked,
            fullSize: true,
          ),
        ),
      ),
    );
    final controls = widget.unlocked
        ? _GaragePaintPicker(
            selected: _paint,
            available: widget.paints,
            onSelect: _saving
                ? null
                : (paint) {
                    HapticFeedbackHelper.select();
                    ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
                    setState(() => _paint = paint);
                  },
          )
        : _GarageUnlockHint(
            reward: _modelReward(car.id),
            correctTotal: widget.correctTotal,
            ink: ink,
          );
    return PopScope(
      canPop: !_saving,
      onPopInvokedWithResult: (didPop, _) {
        if (didPop) {
          ScaffoldMessenger.maybeOf(context)?.clearSnackBars();
        }
      },
      child: AnnotatedRegion<SystemUiOverlayStyle>(
        value:
            (ink == AppColors.black
                    ? SystemUiOverlayStyle.dark
                    : SystemUiOverlayStyle.light)
                .copyWith(
                  statusBarColor: Colors.transparent,
                  systemNavigationBarColor: Colors.transparent,
                  systemNavigationBarContrastEnforced: false,
                ),
        child: Scaffold(
          body: Stack(
            fit: StackFit.expand,
            children: [
              _GarageBackdrop(
                key: const ValueKey('garage-detail-background'),
                car: car,
                locked: !widget.unlocked,
                fullScreen: true,
              ),
              SafeArea(
                child: Center(
                  child: ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 800),
                    child: Padding(
                      padding: const EdgeInsets.all(
                        AppDimensions.screenPadding,
                      ),
                      child: Column(
                        children: [
                          _GarageHeader(
                            title: gameCarName(car.id),
                            onArtwork: true,
                            titleColor: ink,
                            action: widget.unlocked
                                ? Semantics(
                                    label: appL10n.gamesGarageOdometer(
                                      distance,
                                    ),
                                    excludeSemantics: true,
                                    child: _GarageBadge.mileage(distance),
                                  )
                                : null,
                          ),
                          Expanded(
                            child: LayoutBuilder(
                              builder: (context, constraints) {
                                if (constraints.maxHeight < 300 &&
                                    constraints.maxWidth >= 520) {
                                  return Row(
                                    children: [
                                      Expanded(child: Center(child: artwork)),
                                      Expanded(child: Center(child: controls)),
                                    ],
                                  );
                                }
                                if (constraints.maxHeight < 300) {
                                  // Large text can leave less room than the
                                  // paint picker needs on a short phone. Keep
                                  // Save visible and let the preview/paints
                                  // scroll instead of overflowing the footer.
                                  return SingleChildScrollView(
                                    child: Column(
                                      children: [artwork, controls],
                                    ),
                                  ).withScrollFade(
                                    backgroundColor: Colors.transparent,
                                  );
                                }
                                return Column(
                                  children: [
                                    Expanded(
                                      child: Align(
                                        alignment: const Alignment(0, .34),
                                        child: artwork,
                                      ),
                                    ),
                                    controls,
                                  ],
                                );
                              },
                            ),
                          ),
                          if (widget.unlocked) ...[
                            const SizedBox(height: AppDimensions.spacingXXXL),
                            ConstrainedBox(
                              constraints: const BoxConstraints(maxWidth: 420),
                              child: SizedBox(
                                width: double.infinity,
                                child: ElevatedButton(
                                  onPressed: _saving
                                      ? null
                                      : () => _select(car),
                                  child: Text(appL10n.gamesGarageSave),
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _GarageUnlockHint extends StatelessWidget {
  const _GarageUnlockHint({
    required this.reward,
    required this.correctTotal,
    required this.ink,
  });

  final GameGarageReward? reward;
  final int correctTotal;
  final Color ink;

  @override
  Widget build(BuildContext context) {
    final milestone = reward;
    return DefaultTextStyle.merge(
      style: TextStyle(color: ink, fontWeight: FontWeight.w600),
      textAlign: TextAlign.center,
      child: milestone == null
          ? Text(appL10n.gameGaragePremiumCar)
          : ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 320),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(appL10n.gamesGarageUnlockInCity),
                  const SizedBox(height: AppDimensions.spacingS),
                  Text(
                    appL10n.gameAchievementCount(
                      correctTotal.clamp(0, milestone.threshold),
                      milestone.threshold,
                    ),
                  ),
                  const SizedBox(height: AppDimensions.spacingS),
                  LinearProgressIndicator(
                    value: (correctTotal / milestone.threshold).clamp(0, 1),
                  ),
                ],
              ),
            ),
    );
  }
}

/// Keep the swatch geometry, colours and check mark in sync with ride_pause.gd.
class _GaragePaintPicker extends StatelessWidget {
  const _GaragePaintPicker({
    required this.selected,
    required this.available,
    required this.onSelect,
  });

  final String selected;
  final List<String> available;
  final ValueChanged<String>? onSelect;

  @override
  Widget build(BuildContext context) {
    const gap = 8.0;
    const columns = 6;
    return ConstrainedBox(
      constraints: const BoxConstraints(
        maxWidth: columns * 48 + (columns - 1) * gap,
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final size = ((constraints.maxWidth - (columns - 1) * gap) / columns)
              .clamp(38.0, 48.0);
          return Wrap(
            spacing: gap,
            runSpacing: gap,
            alignment: WrapAlignment.center,
            children: [
              for (final paint in GameGarageService.catalogPaints)
                SizedBox.square(
                  dimension: size,
                  child: _GarageSwatch(
                    paint: paint,
                    selected: paint == selected,
                    locked: !available.contains(paint),
                    isRatingExclusive: GameGarageService.ratingPaints.contains(
                      paint,
                    ),
                    onLockedRatingTap: () {
                      final tier =
                          GameGarageService.ratingPaintLeagueTier[paint] ?? 6;
                      _showGarageSnackBar(
                        context,
                        appL10n.gameGaragePaintLeagueHint(
                          LeagueStyle.localizedName(tier),
                        ),
                        duration: const Duration(seconds: 3),
                      );
                    },
                    onSelect: onSelect == null ? null : () => onSelect!(paint),
                  ),
                ),
            ],
          );
        },
      ),
    );
  }
}

class _GarageSwatch extends StatelessWidget {
  const _GarageSwatch({
    required this.paint,
    required this.selected,
    required this.locked,
    this.isRatingExclusive = false,
    this.onLockedRatingTap,
    required this.onSelect,
  });

  final String paint;
  final bool selected, locked, isRatingExclusive;
  final VoidCallback? onLockedRatingTap;
  final VoidCallback? onSelect;

  @override
  Widget build(BuildContext context) {
    final colors = AppColors.of(context);
    final color = gamePaintColors[paint]!;
    final premium = GameGarageService.premiumPaints.contains(paint);
    final luminance = color.computeLuminance();
    final ink = luminance > .5 ? const Color(0xFF121212) : AppColors.white;
    final name = gamePaintName(paint);
    final label = locked ? '$name · ${appL10n.gamesGarageLocked}' : name;
    const outerRadius = BorderRadius.all(Radius.circular(14));
    return Semantics(
      label: label,
      button: true,
      enabled: !locked && onSelect != null,
      selected: selected,
      child: Tooltip(
        message: label,
        excludeFromSemantics: true,
        child: Material(
          type: MaterialType.transparency,
          child: InkWell(
            onTap: locked
                ? (isRatingExclusive ? onLockedRatingTap : null)
                : onSelect,
            borderRadius: outerRadius,
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 180),
              curve: Curves.easeOutCubic,
              padding: EdgeInsets.all(selected ? 4 : 0),
              decoration: BoxDecoration(
                color: colors.cardBackground,
                borderRadius: outerRadius,
              ),
              foregroundDecoration: BoxDecoration(
                borderRadius: outerRadius,
                border: Border.all(
                  width: 2,
                  color: selected
                      ? (luminance < .85 ? color : colors.secondaryText)
                      : Colors.transparent,
                ),
              ),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 180),
                curve: Curves.easeOutCubic,
                decoration: BoxDecoration(
                  color: color,
                  borderRadius: BorderRadius.circular(selected ? 10 : 12),
                  border: luminance > .85
                      ? Border.all(color: colors.divider)
                      : null,
                ),
                child: Stack(
                  fit: StackFit.expand,
                  alignment: Alignment.center,
                  children: [
                    if (paint == GameGarageService.leopard)
                      const CustomPaint(painter: _LeopardSwatch()),
                    if (selected)
                      Icon(Icons.check_rounded, size: 22, color: ink)
                    else if (locked)
                      Center(
                        child: DecoratedBox(
                          decoration: BoxDecoration(
                            color: premium
                                ? AppColors.premiumLime
                                : luminance > .5
                                ? const Color(0xCFFFFFFF)
                                : const Color(0xC91B1A22),
                            shape: BoxShape.circle,
                          ),
                          child: Padding(
                            padding: const EdgeInsets.all(4),
                            child: Icon(
                              isRatingExclusive
                                  ? Icons.emoji_events_rounded
                                  : Icons.lock_rounded,
                              size: 15,
                              color: premium ? AppColors.primaryText : ink,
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
      ),
    );
  }
}

/// A car picture from the engine, cached per model+paint; falls back to the
/// bundled preview in the selected paint while it loads or offline.
class GameCarThumbnail extends StatefulWidget {
  final GameCar car;
  final GameThumbnailLoader? loader;
  final Map<String, Uint8List> cache;

  const GameCarThumbnail({
    super.key,
    required this.car,
    required this.loader,
    required this.cache,
  });

  @override
  State<GameCarThumbnail> createState() => _GameCarThumbnailState();
}

class _GameCarThumbnailState extends State<GameCarThumbnail> {
  Uint8List? _bytes;

  @override
  void initState() {
    super.initState();
    _bytes = widget.cache[widget.car.key];
    if (_bytes == null && widget.loader != null) _load();
  }

  @override
  void didUpdateWidget(GameCarThumbnail old) {
    super.didUpdateWidget(old);
    // Same element, another car (e.g. the HUD button after a pick): drop the
    // old picture instead of showing it until something else rebuilds.
    if (old.car.key != widget.car.key) {
      _bytes = widget.cache[widget.car.key];
      _attempts = 0;
      if (_bytes == null && widget.loader != null) _load();
    }
  }

  int _attempts = 0;
  Timer? _retry;

  @override
  void dispose() {
    _retry?.cancel();
    super.dispose();
  }

  Future<void> _load() async {
    final car = widget.car;
    try {
      final url = await widget.loader!(car.id, car.paint);
      final comma = url.indexOf(',');
      if (comma < 0) {
        // The engine is still loading: ask again shortly, so the real car in
        // its real paint replaces the bundled picture as soon as it can.
        if (_attempts++ < 30) {
          _retry?.cancel();
          _retry = Timer(const Duration(seconds: 1), () {
            if (mounted && widget.car.key == car.key && _bytes == null) {
              _load();
            }
          });
        }
        return;
      }
      final bytes = base64Decode(url.substring(comma + 1));
      widget.cache[car.key] = bytes;
      // A slower render of a previous car must not overwrite the current one.
      if (mounted && widget.car.key == car.key) setState(() => _bytes = bytes);
    } catch (_) {
      /* Keep the fallback picture. */
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    if (bytes != null) {
      return Image.memory(bytes, fit: BoxFit.contain, gaplessPlayback: true);
    }
    final id = widget.car.id;
    final paint = GameGarageService.normalizePaint(widget.car.paint);
    if (GameGarageService.vehicleIds.contains(id)) {
      return Image.asset(
        _garagePreviewAsset(id, paint),
        fit: BoxFit.contain,
        excludeFromSemantics: true,
      );
    }
    return const SizedBox.shrink();
  }
}
