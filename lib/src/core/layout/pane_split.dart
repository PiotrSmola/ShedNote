// Decides whether and where a list-detail layout splits: at a vertical hinge or fold when one crosses the
// layout with room for both panes, otherwise at a comfortable list width. A window with a vertical hinge
// splits even when it is narrower than a tablet. Coordinates of display features are global, so the
// layout's own left edge is passed in.

import 'dart:ui';

class PaneSplit {
  const PaneSplit({required this.listWidth, required this.gap});

  final double listWidth;
  final double gap;

  static const double minSplitWidth = 720;
  static const double minPane = 280;
  static const double minList = 320;
  static const double maxList = 440;
  static const double listFraction = 0.4;

  static bool fits(double width, {List<DisplayFeature> features = const []}) =>
      width >= minSplitWidth || (width >= minPane * 2 && features.any(_isVerticalHinge));

  static bool _isVerticalHinge(DisplayFeature feature) =>
      feature.type != DisplayFeatureType.cutout && feature.bounds.height >= feature.bounds.width;

  static PaneSplit compute({
    required double width,
    required double left,
    required List<DisplayFeature> features,
  }) {
    for (final feature in features) {
      if (!_isVerticalHinge(feature)) continue;
      final bounds = feature.bounds;
      final start = bounds.left - left;
      if (start >= minPane && start + bounds.width <= width - minPane) {
        return PaneSplit(listWidth: start, gap: bounds.width);
      }
    }
    final preferred = (width * listFraction).clamp(minList, maxList);
    return PaneSplit(listWidth: preferred, gap: 0);
  }
}
