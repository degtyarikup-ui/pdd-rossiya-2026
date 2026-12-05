import 'package:flutter/material.dart';
import 'package:pdd_ui/zoomable_image_viewer.dart';

import '../l10n/gen/serbia_strings.dart';

class SerbiaQuestionImage extends StatefulWidget {
  const SerbiaQuestionImage({
    super.key,
    required this.path,
    this.height = 220,
    this.onViewerChanged,
    this.enabled = true,
  });
  final String path;
  final double height;
  final ValueChanged<bool>? onViewerChanged;
  final bool enabled;

  @override
  State<SerbiaQuestionImage> createState() => _SerbiaQuestionImageState();
}

class _SerbiaQuestionImageState extends State<SerbiaQuestionImage> {
  final _heroTag = Object();
  bool _open = false;

  Future<void> _zoom() async {
    if (_open || !widget.enabled) return;
    _open = true;
    final strings = SerbiaStrings.of(context);
    final notify = widget.onViewerChanged;
    notify?.call(true);
    try {
      await showPddZoomableImage(
        context: context,
        image: Image.asset(widget.path, fit: BoxFit.contain),
        heroTag: _heroTag,
        zoomLabel: strings.imageZoom,
        closeLabel: strings.close,
      );
    } finally {
      _open = false;
      notify?.call(false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final strings = SerbiaStrings.of(context);
    return Semantics(
      button: true,
      label: strings.imageZoom,
      onTap: widget.enabled ? _zoom : null,
      child: InkWell(
        excludeFromSemantics: true,
        onTap: widget.enabled ? _zoom : null,
        borderRadius: BorderRadius.circular(8),
        child: ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: Stack(
            children: [
              Hero(
                tag: _heroTag,
                child: Image.asset(
                  widget.path,
                  width: double.infinity,
                  height: widget.height,
                  fit: BoxFit.contain,
                  excludeFromSemantics: true,
                  errorBuilder: (_, _, _) =>
                      Center(child: Text(strings.imageUnavailable)),
                ),
              ),
              const Positioned(right: 6, bottom: 6, child: ZoomHintBadge()),
            ],
          ),
        ),
      ),
    );
  }
}
