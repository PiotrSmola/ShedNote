// Side-by-side list and detail panes for wide windows. Splits at a vertical hinge or fold when there is one;
// the layout measures its own position after layout because hinge bounds are given in screen coordinates.
// Before the layout exists, screens ask `fits` with the space they have, assumed to end at the right edge.

import 'package:material_ui/material_ui.dart';

import '../layout/pane_split.dart';

class ListDetailLayout extends StatefulWidget {
  const ListDetailLayout({super.key, required this.list, required this.detail});

  final Widget list;
  final Widget detail;

  static bool fits(BuildContext context, BoxConstraints constraints) => PaneSplit.fits(
    width: constraints.maxWidth,
    left: MediaQuery.sizeOf(context).width - constraints.maxWidth,
    features: MediaQuery.displayFeaturesOf(context),
  );

  @override
  State<ListDetailLayout> createState() => _ListDetailLayoutState();
}

class _ListDetailLayoutState extends State<ListDetailLayout> {
  double _left = 0;

  void _measure() {
    if (!mounted) return;
    final box = context.findRenderObject();
    if (box is! RenderBox || !box.hasSize) return;
    final left = box.localToGlobal(Offset.zero).dx;
    if ((left - _left).abs() > 0.5) setState(() => _left = left);
  }

  @override
  Widget build(BuildContext context) {
    final features = MediaQuery.displayFeaturesOf(context);
    if (features.isNotEmpty) WidgetsBinding.instance.addPostFrameCallback((_) => _measure());
    return LayoutBuilder(
      builder: (context, constraints) {
        final split = PaneSplit.compute(width: constraints.maxWidth, left: _left, features: features);
        return Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            SizedBox(width: split.listWidth, child: widget.list),
            if (split.gap > 0) SizedBox(width: split.gap) else const VerticalDivider(width: 1),
            Expanded(child: widget.detail),
          ],
        );
      },
    );
  }
}
