// Builds the light and dark Material 3 themes for ShedNote (plain or festive) from the palette, font and
// spacing tokens.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'app_colors.dart';
import 'app_spacing.dart';

abstract final class AppFonts {
  static const String heading = 'BarlowSemiCondensed';
  static const String body = 'SourceSans3';
}

@immutable
class AppTextStyles extends ThemeExtension<AppTextStyles> {
  const AppTextStyles({
    required this.highlightedSubtitle,
    required this.positiveLabel,
    required this.fieldLabel,
  });

  final TextStyle highlightedSubtitle;
  final TextStyle positiveLabel;
  final TextStyle fieldLabel;

  static AppTextStyles of(BuildContext context) => Theme.of(context).extension<AppTextStyles>()!;

  @override
  AppTextStyles copyWith({TextStyle? highlightedSubtitle, TextStyle? positiveLabel, TextStyle? fieldLabel}) =>
      AppTextStyles(
        highlightedSubtitle: highlightedSubtitle ?? this.highlightedSubtitle,
        positiveLabel: positiveLabel ?? this.positiveLabel,
        fieldLabel: fieldLabel ?? this.fieldLabel,
      );

  @override
  AppTextStyles lerp(AppTextStyles? other, double t) {
    if (other == null) return this;
    return AppTextStyles(
      highlightedSubtitle: TextStyle.lerp(highlightedSubtitle, other.highlightedSubtitle, t)!,
      positiveLabel: TextStyle.lerp(positiveLabel, other.positiveLabel, t)!,
      fieldLabel: TextStyle.lerp(fieldLabel, other.fieldLabel, t)!,
    );
  }
}

@immutable
class FestiveDecor extends ThemeExtension<FestiveDecor> {
  const FestiveDecor(this.colors);

  final FestiveColors colors;

  static FestiveColors? of(BuildContext context) => Theme.of(context).extension<FestiveDecor>()?.colors;

  @override
  FestiveDecor copyWith({FestiveColors? colors}) => FestiveDecor(colors ?? this.colors);

  @override
  FestiveDecor lerp(FestiveDecor? other, double t) => t < 0.5 || other == null ? this : other;
}

ThemeData buildAppTheme([AppPalette palette = AppPalette.light]) {
  final c = palette;
  final scheme = ColorScheme(
    brightness: c.brightness,
    primary: c.accent,
    onPrimary: c.onAccent,
    primaryContainer: c.accentSoft,
    onPrimaryContainer: c.ink,
    secondary: c.positive,
    onSecondary: c.onAccent,
    secondaryContainer: c.positiveSoft,
    onSecondaryContainer: c.ink,
    error: c.accent,
    onError: c.onAccent,
    surface: c.paper,
    onSurface: c.ink,
    onSurfaceVariant: c.inkMuted,
    surfaceContainerLowest: c.paperRaised,
    surfaceContainerLow: c.paperRaised,
    surfaceContainer: c.paper,
    surfaceContainerHigh: c.paperRaised,
    surfaceContainerHighest: c.placeholder,
    outline: c.inkMuted,
    outlineVariant: c.rule,
    inverseSurface: c.inverse,
    onInverseSurface: c.onInverse,
    inversePrimary: c.inverseAccent,
    shadow: c.shadow,
    scrim: c.shadow,
  );
  final dark = c.brightness == Brightness.dark;

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: AppFonts.body);
  final overlay = (dark ? SystemUiOverlayStyle.light : SystemUiOverlayStyle.dark).copyWith(
    statusBarColor: const Color(0x00000000),
    systemNavigationBarColor: const Color(0x00000000),
  );
  TextStyle heading(TextStyle? style, double size) => (style ?? const TextStyle()).copyWith(
    fontFamily: AppFonts.heading,
    fontWeight: FontWeight.w600,
    fontSize: size,
    color: c.ink,
  );

  final textTheme = base.textTheme.copyWith(
    headlineMedium: heading(base.textTheme.headlineMedium, 32),
    headlineSmall: heading(base.textTheme.headlineSmall, 28),
    titleLarge: heading(base.textTheme.titleLarge, 24),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, color: c.inkMuted),
    labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm));

  return base.copyWith(
    scaffoldBackgroundColor: c.paper,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: c.paper,
      foregroundColor: c.ink,
      surfaceTintColor: c.paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
      shape: Border(bottom: BorderSide(color: c.rule)),
      systemOverlayStyle: overlay,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: c.paperRaised,
      indicatorColor: c.accentSoft,
      surfaceTintColor: c.paperRaised,
      labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium?.copyWith(fontSize: 14)),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(color: states.contains(WidgetState.selected) ? c.accent : c.inkMuted),
      ),
    ),
    cardTheme: CardThemeData(
      color: c.paperRaised,
      surfaceTintColor: c.paperRaised,
      elevation: 0,
      margin: EdgeInsets.zero,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusMd),
        side: BorderSide(color: c.rule),
      ),
    ),
    chipTheme: ChipThemeData(
      backgroundColor: c.paperRaised,
      selectedColor: c.accentSoft,
      side: BorderSide(color: c.rule),
      labelStyle: textTheme.labelLarge?.copyWith(color: c.ink),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm)),
    ),
    navigationRailTheme: NavigationRailThemeData(
      backgroundColor: c.paperRaised,
      indicatorColor: c.accentSoft,
      selectedIconTheme: IconThemeData(color: c.accent),
      unselectedIconTheme: IconThemeData(color: c.inkMuted),
      selectedLabelTextStyle: textTheme.labelLarge?.copyWith(color: c.ink),
      unselectedLabelTextStyle: textTheme.labelLarge?.copyWith(color: c.inkMuted),
    ),
    dividerTheme: DividerThemeData(color: c.rule, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      minVerticalPadding: AppSpacing.sm,
      titleTextStyle: textTheme.titleMedium?.copyWith(color: c.ink),
      subtitleTextStyle: textTheme.bodyMedium,
      iconColor: c.inkMuted,
      selectedColor: c.ink,
      selectedTileColor: c.accentSoft,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: c.accent,
      foregroundColor: c.onAccent,
      extendedTextStyle: textTheme.labelLarge,
      shape: shape,
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        minimumSize: const Size(AppSpacing.touchTarget, AppSpacing.touchTarget),
        shape: shape,
        textStyle: textTheme.labelLarge,
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        minimumSize: const Size(AppSpacing.touchTarget, AppSpacing.touchTarget),
        shape: shape,
        side: BorderSide(color: c.rule),
        foregroundColor: c.ink,
        textStyle: textTheme.labelLarge,
      ),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(
        minimumSize: const Size(AppSpacing.touchTarget, AppSpacing.touchTarget),
        textStyle: textTheme.labelLarge,
      ),
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: c.paperRaised,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: BorderSide(color: c.rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: BorderSide(color: c.rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: BorderSide(color: c.accent, width: 2),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: c.accentSoft,
        selectedForegroundColor: c.ink,
        side: BorderSide(color: c.rule),
        textStyle: textTheme.labelLarge,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    extensions: [
      AppTextStyles(
        highlightedSubtitle: textTheme.bodyMedium!.copyWith(color: c.accent, fontWeight: FontWeight.w600),
        positiveLabel: textTheme.bodyMedium!.copyWith(color: c.positive, fontWeight: FontWeight.w600),
        fieldLabel: textTheme.labelLarge!.copyWith(color: c.inkMuted),
      ),
      if (c.festive case final festive?) FestiveDecor(festive),
    ],
  );
}
