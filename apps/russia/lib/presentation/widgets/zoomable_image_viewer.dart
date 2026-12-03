import 'package:flutter/material.dart';
import 'package:pdd_app/l10n/l10n.dart';
import 'package:pdd_ui/zoomable_image_viewer.dart';
export 'package:pdd_ui/zoomable_image_viewer.dart' show ZoomHintBadge;

Future<void> showZoomableImage({
  required BuildContext context,
  required Widget image,
  required Object heroTag,
}) => showPddZoomableImage(
  context: context,
  image: image,
  heroTag: heroTag,
  zoomLabel: appL10n.zoomIn,
  closeLabel: appL10n.close,
);
