import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';
import 'package:pdd_israel/core/constants/app_colors.dart';

/// Shared by the study grid and the wide dashboard. The artwork is always a
/// white glyph, so the original PNG blue never gets lost in a dark theme.
enum StudyMode {
  topics('topics.png', AppColors.accent),
  tickets('tickets.png', Color(0xFF5658DE)),
  mistakes('errors.png', AppColors.red),
  favorites('favorites.png', Color(0xFFEA8A00)),
  rate('rate.svg', AppColors.accent),
  marathon('marathon.svg', Color(0xFF009D79));

  const StudyMode(this.file, this.tint);

  final String file;
  final Color tint;

  Color badgeText(AppThemeColors colors) => colors.isDark
      ? Color.lerp(tint, colors.white, .55)!
      : Color.lerp(tint, colors.black, .36)!;
}

class StudyModeIcon extends StatelessWidget {
  const StudyModeIcon({
    super.key,
    required this.mode,
    required this.size,
    this.loading = false,
  });

  final StudyMode mode;
  final double size;
  final bool loading;

  @override
  Widget build(BuildContext context) {
    final asset = 'assets/images/home_icon_${mode.file}';
    return ExcludeSemantics(
      child: Container(
        width: size,
        height: size,
        padding: EdgeInsets.all(size * .18),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: [
              Color.lerp(mode.tint, Colors.white, .24)!,
              mode.tint,
              Color.lerp(mode.tint, Colors.black, .12)!,
            ],
          ),
          borderRadius: BorderRadius.circular(size * .32),
        ),
        child: loading
            ? const CircularProgressIndicator(
                strokeWidth: 2,
                color: Colors.white,
              )
            : asset.endsWith('.svg')
            ? SvgPicture.asset(
                asset,
                colorFilter: const ColorFilter.mode(
                  Colors.white,
                  BlendMode.srcIn,
                ),
              )
            : Image.asset(
                asset,
                color: Colors.white,
                filterQuality: FilterQuality.high,
                gaplessPlayback: true,
              ),
      ),
    );
  }
}
