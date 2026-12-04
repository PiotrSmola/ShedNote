// Widget tests for the festive decorations: hidden with the plain theme, painted in both festive palettes.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shednote/src/core/theme/app_colors.dart';
import 'package:shednote/src/core/theme/app_theme.dart';
import 'package:shednote/src/core/widgets/festive_decorations.dart';

Widget _host(AppPalette palette) => MaterialApp(
  theme: buildAppTheme(palette),
  home: const Scaffold(body: Column(children: [FestiveSprig(), FestiveGarland()])),
);

void main() {
  testWidgets('plain palettes draw no decorations', (tester) async {
    for (final palette in [AppPalette.light, AppPalette.dark]) {
      await tester.pumpWidget(_host(palette));
      await tester.pumpAndSettle();
      expect(
        find.byType(CustomPaint).evaluate().where((e) => (e.widget as CustomPaint).painter is SprigPainter),
        isEmpty,
      );
      expect(tester.getSize(find.byType(FestiveSprig)), Size.zero);
    }
  });

  testWidgets('festive palettes paint the sprig and garland without errors', (tester) async {
    for (final palette in [AppPalette.festiveLight, AppPalette.festiveDark]) {
      await tester.pumpWidget(_host(palette));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final painters = tester.widgetList<CustomPaint>(find.byType(CustomPaint)).map((w) => w.painter);
      expect(painters.whereType<SprigPainter>().single.colors, palette.festive);
      expect(painters.whereType<GarlandPainter>(), hasLength(1));
      expect(tester.getSize(find.byType(FestiveGarland)).height, greaterThan(0));
    }
  });

  test('painters repaint only when the colours change', () {
    expect(SprigPainter(FestiveColors.light).shouldRepaint(SprigPainter(FestiveColors.light)), isFalse);
    expect(SprigPainter(FestiveColors.light).shouldRepaint(SprigPainter(FestiveColors.dark)), isTrue);
    expect(GarlandPainter(FestiveColors.dark).shouldRepaint(GarlandPainter(FestiveColors.light)), isTrue);
  });
}
