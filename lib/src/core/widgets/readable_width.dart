// Keeps forms, details and settings at a readable width on tablets, unfolded phones and in landscape by
// centring the content and capping its width, and clear of display cutouts and the gesture area.

import 'package:material_ui/material_ui.dart';

class ReadableWidth extends StatelessWidget {
  const ReadableWidth({super.key, required this.child});

  static const double maxWidth = 720;

  final Widget child;

  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) {
      final side = ((constraints.maxWidth - maxWidth) / 2).clamp(0.0, double.infinity);
      return SafeArea(
        top: false,
        child: Padding(
          padding: EdgeInsets.symmetric(horizontal: side),
          child: child,
        ),
      );
    },
  );
}
