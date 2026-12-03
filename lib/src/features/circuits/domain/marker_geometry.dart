// Pure geometry for switchboard markers: fitting the photo into the viewer and converting between
// positions on the displayed photo and coordinates normalised to the image (0–1).

import 'dart:ui';

Size fitContain(Size image, Size box) {
  if (image.isEmpty || box.isEmpty) return Size.zero;
  final scale = (box.width / image.width) < (box.height / image.height)
      ? box.width / image.width
      : box.height / image.height;
  return Size(image.width * scale, image.height * scale);
}

Offset normalisedFromLocal(Offset local, Size displayed) {
  if (displayed.isEmpty) return Offset.zero;
  return Offset((local.dx / displayed.width).clamp(0.0, 1.0), (local.dy / displayed.height).clamp(0.0, 1.0));
}

Offset localFromNormalised(Offset normalised, Size displayed) =>
    Offset(normalised.dx * displayed.width, normalised.dy * displayed.height);
