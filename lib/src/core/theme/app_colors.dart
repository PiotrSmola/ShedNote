// Colour tokens of the ShedNote "workshop notebook" look, as a light (paper) and a dark (charcoal) palette.
// Feature code reads colours from the theme's ColorScheme, never from these constants directly.

import 'package:flutter/widgets.dart';

@immutable
class AppPalette {
  const AppPalette({
    required this.brightness,
    required this.paper,
    required this.paperRaised,
    required this.ink,
    required this.inkMuted,
    required this.accent,
    required this.onAccent,
    required this.accentSoft,
    required this.rule,
    required this.positive,
    required this.positiveSoft,
    required this.placeholder,
    required this.inverse,
    required this.onInverse,
    required this.inverseAccent,
    required this.shadow,
  });

  final Brightness brightness;
  final Color paper;
  final Color paperRaised;
  final Color ink;
  final Color inkMuted;
  final Color accent;
  final Color onAccent;
  final Color accentSoft;
  final Color rule;
  final Color positive;
  final Color positiveSoft;
  final Color placeholder;
  final Color inverse;
  final Color onInverse;
  final Color inverseAccent;
  final Color shadow;

  static const AppPalette light = AppPalette(
    brightness: Brightness.light,
    paper: Color(0xFFF7F4EC),
    paperRaised: Color(0xFFFBF9F4),
    ink: Color(0xFF252720),
    inkMuted: Color(0xFF5C5E55),
    accent: Color(0xFF963F2C),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFEBD9D2),
    rule: Color(0xFFD8D3C7),
    positive: Color(0xFF365C43),
    positiveSoft: Color(0xFFDCE6DE),
    placeholder: Color(0xFFE9E5DA),
    inverse: Color(0xFF252720),
    onInverse: Color(0xFFF7F4EC),
    inverseAccent: Color(0xFFF0A48E),
    shadow: Color(0x66000000),
  );

  static const AppPalette dark = AppPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF1B1A17),
    paperRaised: Color(0xFF24231F),
    ink: Color(0xFFECE7DB),
    inkMuted: Color(0xFFB3AD9F),
    accent: Color(0xFFE38D74),
    onAccent: Color(0xFF2B120A),
    accentSoft: Color(0xFF4A2B22),
    rule: Color(0xFF3A3832),
    positive: Color(0xFF8FC29F),
    positiveSoft: Color(0xFF223629),
    placeholder: Color(0xFF2E2C27),
    inverse: Color(0xFFECE7DB),
    onInverse: Color(0xFF1B1A17),
    inverseAccent: Color(0xFF963F2C),
    shadow: Color(0x99000000),
  );
}
