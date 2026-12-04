// Unit tests for the list-detail split: when a layout splits (wide windows, or narrower ones with a vertical
// hinge), a comfortable list width without a hinge, the hinge position when a vertical hinge or fold crosses
// the layout, and ignoring hinges that leave no room for a pane.

import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:shednote/src/core/layout/pane_split.dart';

DisplayFeature _feature(Rect bounds, {DisplayFeatureType type = DisplayFeatureType.hinge}) => DisplayFeature(
  bounds: bounds,
  type: type,
  state: type == DisplayFeatureType.cutout
      ? DisplayFeatureState.unknown
      : DisplayFeatureState.postureHalfOpened,
);

void main() {
  test('only wide layouts split', () {
    expect(PaneSplit.fits(width: 719), isFalse);
    expect(PaneSplit.fits(width: 720), isTrue);
  });

  test('a vertical hinge with room for both panes lets a narrower window split', () {
    final fold = _feature(const Rect.fromLTWH(400, 0, 0, 670), type: DisplayFeatureType.fold);
    expect(PaneSplit.fits(width: 714, features: [fold]), isTrue);
    expect(PaneSplit.fits(width: 559, features: [fold]), isFalse);
    expect(PaneSplit.fits(width: 592, left: 81, features: [fold]), isFalse);
    expect(PaneSplit.fits(width: 714, left: 89, features: [fold]), isTrue);
    expect(PaneSplit.fits(width: 714, features: [_feature(const Rect.fromLTWH(0, 330, 800, 0))]), isFalse);
    expect(
      PaneSplit.fits(
        width: 714,
        features: [_feature(const Rect.fromLTWH(380, 0, 40, 40), type: DisplayFeatureType.cutout)],
      ),
      isFalse,
    );
  });

  test('without a hinge the list takes 40% within limits', () {
    expect(PaneSplit.compute(width: 1000, left: 0, features: const []).listWidth, 400);
    expect(PaneSplit.compute(width: 2000, left: 0, features: const []).listWidth, PaneSplit.maxList);
    expect(PaneSplit.compute(width: 720, left: 0, features: const []).listWidth, PaneSplit.minList);
    expect(PaneSplit.compute(width: 1000, left: 0, features: const []).gap, 0);
  });

  test('a vertical hinge splits the panes on both sides of it, relative to the layout', () {
    final split = PaneSplit.compute(
      width: 1100,
      left: 80,
      features: [_feature(const Rect.fromLTWH(600, 0, 30, 900))],
    );
    expect(split.listWidth, 520);
    expect(split.gap, 30);
  });

  test('a zero-width fold also splits', () {
    final split = PaneSplit.compute(
      width: 1200,
      left: 0,
      features: [_feature(const Rect.fromLTWH(600, 0, 0, 900), type: DisplayFeatureType.fold)],
    );
    expect(split.listWidth, 600);
    expect(split.gap, 0);
  });

  test('horizontal hinges, cutouts and hinges too close to an edge are ignored', () {
    for (final feature in [
      _feature(const Rect.fromLTWH(0, 400, 1200, 20)),
      _feature(const Rect.fromLTWH(600, 0, 40, 60), type: DisplayFeatureType.cutout),
      _feature(const Rect.fromLTWH(100, 0, 20, 900)),
    ]) {
      expect(PaneSplit.compute(width: 1200, left: 0, features: [feature]).gap, 0);
    }
  });
}
