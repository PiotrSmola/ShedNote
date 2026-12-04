// Colour tokens of the ShedNote "workshop notebook" look: light (paper) and dark (charcoal) palettes, their
// festive (Christmas) variants and the colours of the festive decorations. Feature code reads colours from
// the theme, never from these constants directly.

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
    this.festive,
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
  final FestiveColors? festive;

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

  static const AppPalette festiveLight = AppPalette(
    brightness: Brightness.light,
    paper: Color(0xFFF8F3EA),
    paperRaised: Color(0xFFFCF9F3),
    ink: Color(0xFF232821),
    inkMuted: Color(0xFF575D53),
    accent: Color(0xFFA6261D),
    onAccent: Color(0xFFFFFFFF),
    accentSoft: Color(0xFFF1D8D3),
    rule: Color(0xFFDCD3C3),
    positive: Color(0xFF1F5C3A),
    positiveSoft: Color(0xFFD6E7DB),
    placeholder: Color(0xFFEAE4D7),
    inverse: Color(0xFF232821),
    onInverse: Color(0xFFF8F3EA),
    inverseAccent: Color(0xFFF2A097),
    shadow: Color(0x66000000),
    festive: FestiveColors.light,
  );

  static const AppPalette festiveDark = AppPalette(
    brightness: Brightness.dark,
    paper: Color(0xFF151A17),
    paperRaised: Color(0xFF1D2420),
    ink: Color(0xFFECE7DB),
    inkMuted: Color(0xFFB0B3A8),
    accent: Color(0xFFEF8C82),
    onAccent: Color(0xFF3A0B07),
    accentSoft: Color(0xFF4E201C),
    rule: Color(0xFF333A33),
    positive: Color(0xFF8ED0A2),
    positiveSoft: Color(0xFF1E3A29),
    placeholder: Color(0xFF29302B),
    inverse: Color(0xFFECE7DB),
    onInverse: Color(0xFF151A17),
    inverseAccent: Color(0xFFA6261D),
    shadow: Color(0x99000000),
    festive: FestiveColors.dark,
  );
}

@immutable
class FestiveColors {
  const FestiveColors({
    required this.needleLight,
    required this.needleDark,
    required this.stem,
    required this.holly,
    required this.hollyVein,
    required this.red,
    required this.gold,
    required this.green,
    required this.silver,
    required this.cord,
    required this.shine,
    required this.shade,
    required this.glow,
  });

  final Color needleLight;
  final Color needleDark;
  final Color stem;
  final Color holly;
  final Color hollyVein;
  final Color red;
  final Color gold;
  final Color green;
  final Color silver;
  final Color cord;
  final Color shine;
  final Color shade;
  final Color glow;

  static const FestiveColors light = FestiveColors(
    needleLight: Color(0xFF4F8A5B),
    needleDark: Color(0xFF24563A),
    stem: Color(0xFF6B4A33),
    holly: Color(0xFF2E6B3F),
    hollyVein: Color(0xFF8DBA8F),
    red: Color(0xFFC0392B),
    gold: Color(0xFFD9A43A),
    green: Color(0xFF3F8F6B),
    silver: Color(0xFFB9BDC2),
    cord: Color(0xFF5B4A3B),
    shine: Color(0xFFFFFDF7),
    shade: Color(0xFF1A120C),
    glow: Color(0xFFFFE3A3),
  );

  static const FestiveColors dark = FestiveColors(
    needleLight: Color(0xFF6FAE7C),
    needleDark: Color(0xFF3A7550),
    stem: Color(0xFF8A6A50),
    holly: Color(0xFF4C8F5D),
    hollyVein: Color(0xFFA9D3AA),
    red: Color(0xFFE0544A),
    gold: Color(0xFFEDC062),
    green: Color(0xFF5DB78F),
    silver: Color(0xFFD3D7DC),
    cord: Color(0xFFA08C78),
    shine: Color(0xFFFFFDF7),
    shade: Color(0xFF07090A),
    glow: Color(0xFFFFE3A3),
  );
}
