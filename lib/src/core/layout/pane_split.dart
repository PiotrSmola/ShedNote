// Decides whether and where a list-detail layout splits: at a vertical hinge or fold when one crosses the
// layout with room for both panes, otherwise at a comfortable list width. A window narrower than a tablet
// splits only when such a hinge leaves room for both panes. Coordinates of display features are global, so the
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

  static bool fits({required double width, double left = 0, List<DisplayFeature> features = const []}) =>
      width >= minSplitWidth || _atHinge(width: width, left: left, features: features) != null;

  static PaneSplit compute({
    required double width,
    required double left,
    required List<DisplayFeature> features,
  }) =>
      _atHinge(width: width, left: left, features: features) ??
      PaneSplit(listWidth: (width * listFraction).clamp(minList, maxList), gap: 0);

  static PaneSplit? _atHinge({
    required double width,
    required double left,
    required List<DisplayFeature> features,
  }) {
    for (final feature in features) {
      final bounds = feature.bounds;
      if (feature.type == DisplayFeatureType.cutout || bounds.height < bounds.width) continue;
      final start = bounds.left - left;
      if (start >= minPane && start + bounds.width <= width - minPane) {
        return PaneSplit(listWidth: start, gap: bounds.width);
      }
    }
    return null;
  }
}
