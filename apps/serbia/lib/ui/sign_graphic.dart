import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../catalog.dart';
import '../l10n/gen/serbia_strings.dart';

class SerbiaSignGraphic extends StatelessWidget {
  const SerbiaSignGraphic(
    this.sign, {
    super.key,
    required this.size,
    this.semanticLabel,
  });

  final SerbiaSign sign;
  final double size;
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    Widget unavailable() => SizedBox.square(
      dimension: size,
      child: Icon(
        Icons.image_not_supported_outlined,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        semanticLabel: SerbiaStrings.of(context).imageUnavailable,
      ),
    );
    final path = sign.imageAsset;
    if (path.endsWith('.png')) {
      return Image.asset(
        path,
        width: size,
        height: size,
        fit: BoxFit.contain,
        semanticLabel: semanticLabel,
        excludeFromSemantics: semanticLabel == null,
        errorBuilder: (_, _, _) => unavailable(),
      );
    }
    return SvgPicture.asset(
      path,
      width: size,
      height: size,
      fit: BoxFit.contain,
      semanticsLabel: semanticLabel,
      excludeFromSemantics: semanticLabel == null,
      errorBuilder: (_, _, _) => unavailable(),
    );
  }
}
