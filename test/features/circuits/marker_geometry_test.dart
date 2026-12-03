// Unit tests for fitting the photo into the viewer and converting marker positions both ways.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/features/circuits/domain/marker_geometry.dart';

void main() {
  test('fits a landscape photo to the box width and a portrait photo to its height', () {
    expect(fitContain(const Size(4000, 3000), const Size(400, 600)), const Size(400, 300));
    expect(fitContain(const Size(3000, 4000), const Size(600, 400)), const Size(300, 400));
    expect(fitContain(Size.zero, const Size(100, 100)), Size.zero);
  });

  test('normalised positions do not depend on the displayed size', () {
    const point = Offset(0.25, 0.8);
    for (final displayed in const [Size(400, 300), Size(1200, 900)]) {
      final local = localFromNormalised(point, displayed);
      final back = normalisedFromLocal(local, displayed);
      expect(back.dx, closeTo(point.dx, 1e-9));
      expect(back.dy, closeTo(point.dy, 1e-9));
    }
  });

  test('taps outside the photo are clamped to its edges', () {
    expect(normalisedFromLocal(const Offset(-10, 500), const Size(200, 100)), const Offset(0, 1));
  });
}
