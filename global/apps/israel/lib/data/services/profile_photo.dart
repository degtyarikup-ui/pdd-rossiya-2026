import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:image_picker/image_picker.dart';

Future<Uint8List?> pickProfilePhoto() async {
  final file = await ImagePicker().pickImage(
    source: ImageSource.gallery,
    maxWidth: 1024,
    maxHeight: 1024,
    requestFullMetadata: false,
  );
  if (file == null) return null;
  if (await file.length() > 16 * 1024 * 1024) throw const FormatException();
  return prepareProfilePhoto(await file.readAsBytes());
}

/// Redraw the first frame so only the visible square leaves the device.
Future<Uint8List> prepareProfilePhoto(Uint8List source) async {
  const size = 160;
  final codec = await ui.instantiateImageCodecWithSize(
    await ui.ImmutableBuffer.fromUint8List(source),
    getTargetSize: (width, height) {
      final scale = math.min(1.0, 1024 / math.max(width, height));
      return ui.TargetImageSize(
        width: math.max(1, (width * scale).round()),
        height: math.max(1, (height * scale).round()),
      );
    },
  );
  ui.Image? image;
  ui.Picture? picture;
  ui.Image? thumb;
  try {
    image = (await codec.getNextFrame()).image;
    final side = math.min(image.width, image.height).toDouble();
    final recorder = ui.PictureRecorder();
    ui.Canvas(recorder).drawImageRect(
      image,
      ui.Rect.fromLTWH(
        (image.width - side) / 2,
        (image.height - side) / 2,
        side,
        side,
      ),
      ui.Rect.fromLTWH(0, 0, size.toDouble(), size.toDouble()),
      ui.Paint()..filterQuality = ui.FilterQuality.high,
    );
    picture = recorder.endRecording();
    thumb = await picture.toImage(size, size);
    final bytes = await thumb.toByteData(format: ui.ImageByteFormat.png);
    if (bytes == null) throw const FormatException();
    return bytes.buffer.asUint8List(bytes.offsetInBytes, bytes.lengthInBytes);
  } finally {
    thumb?.dispose();
    picture?.dispose();
    image?.dispose();
    codec.dispose();
  }
}
