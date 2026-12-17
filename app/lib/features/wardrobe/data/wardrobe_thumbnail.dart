import 'dart:math' as math;
import 'dart:typed_data';
import 'dart:ui' as ui;

/// Keep transparent cutouts and the original aspect ratio.
Future<Uint8List> createWardrobeThumbnail(Uint8List bytes) async {
  final codec = await ui.instantiateImageCodec(bytes);
  try {
    final image = (await codec.getNextFrame()).image;
    try {
      final scale = 384 / math.max(image.width, image.height);
      if (scale >= 1) return bytes;
      final width = math.max(1, (image.width * scale).round());
      final height = math.max(1, (image.height * scale).round());
      final recorder = ui.PictureRecorder();
      final canvas = ui.Canvas(recorder);
      canvas.drawImageRect(
          image,
          ui.Rect.fromLTWH(
              0, 0, image.width.toDouble(), image.height.toDouble()),
          ui.Rect.fromLTWH(0, 0, width.toDouble(), height.toDouble()),
          ui.Paint()..filterQuality = ui.FilterQuality.medium);
      final picture = recorder.endRecording();
      try {
        final preview = await picture.toImage(width, height);
        try {
          final data = await preview.toByteData(format: ui.ImageByteFormat.png);
          if (data == null) throw StateError('缩略图编码失败');
          return data.buffer
              .asUint8List(data.offsetInBytes, data.lengthInBytes);
        } finally {
          preview.dispose();
        }
      } finally {
        picture.dispose();
      }
    } finally {
      image.dispose();
    }
  } finally {
    codec.dispose();
  }
}
