// Reads the pixel size of an image file with the same decoder that displays it, so stored sizes match
// what the user sees (including orientation handling).

import 'dart:io';
import 'dart:ui' as ui;

abstract interface class ImageSizeReader {
  Future<ui.Size?> read(File file);
}

class DecodingImageSizeReader implements ImageSizeReader {
  @override
  Future<ui.Size?> read(File file) async {
    try {
      final buffer = await ui.ImmutableBuffer.fromUint8List(await file.readAsBytes());
      final codec = await ui.instantiateImageCodecFromBuffer(buffer);
      final frame = await codec.getNextFrame();
      final size = ui.Size(frame.image.width.toDouble(), frame.image.height.toDouble());
      frame.image.dispose();
      codec.dispose();
      return size;
    } on Exception {
      return null;
    }
  }
}
