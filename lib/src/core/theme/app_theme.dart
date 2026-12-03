// Builds the Material 3 theme for ShedNote from the colour, font and spacing tokens.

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

ThemeData buildAppTheme() {
  const scheme = ColorScheme(
    brightness: Brightness.light,
    primary: AppColors.brick,
    onPrimary: AppColors.onBrick,
    primaryContainer: AppColors.brickSoft,
    onPrimaryContainer: AppColors.graphite,
    secondary: AppColors.green,
    onSecondary: AppColors.onBrick,
    secondaryContainer: AppColors.greenSoft,
    onSecondaryContainer: AppColors.graphite,
    error: AppColors.brick,
    onError: AppColors.onBrick,
    surface: AppColors.paper,
    onSurface: AppColors.graphite,
    onSurfaceVariant: AppColors.graphiteMuted,
    surfaceContainerLowest: AppColors.paperRaised,
    surfaceContainerLow: AppColors.paperRaised,
    surfaceContainer: AppColors.paper,
    surfaceContainerHigh: AppColors.paperRaised,
    surfaceContainerHighest: AppColors.placeholder,
    outline: AppColors.graphiteMuted,
    outlineVariant: AppColors.rule,
  );

  final base = ThemeData(colorScheme: scheme, useMaterial3: true, fontFamily: AppFonts.body);
  TextStyle heading(TextStyle? style, double size) => (style ?? const TextStyle()).copyWith(
    fontFamily: AppFonts.heading,
    fontWeight: FontWeight.w600,
    fontSize: size,
    color: AppColors.graphite,
  );

  final textTheme = base.textTheme.copyWith(
    headlineMedium: heading(base.textTheme.headlineMedium, 32),
    headlineSmall: heading(base.textTheme.headlineSmall, 28),
    titleLarge: heading(base.textTheme.titleLarge, 24),
    titleMedium: base.textTheme.titleMedium?.copyWith(fontSize: 18, fontWeight: FontWeight.w600),
    bodyLarge: base.textTheme.bodyLarge?.copyWith(fontSize: 16),
    bodyMedium: base.textTheme.bodyMedium?.copyWith(fontSize: 16, color: AppColors.graphiteMuted),
    labelLarge: base.textTheme.labelLarge?.copyWith(fontSize: 16, fontWeight: FontWeight.w600),
  );

  final shape = RoundedRectangleBorder(borderRadius: BorderRadius.circular(AppSpacing.radiusSm));

  return base.copyWith(
    scaffoldBackgroundColor: AppColors.paper,
    textTheme: textTheme,
    appBarTheme: AppBarTheme(
      backgroundColor: AppColors.paper,
      foregroundColor: AppColors.graphite,
      surfaceTintColor: AppColors.paper,
      elevation: 0,
      scrolledUnderElevation: 0,
      centerTitle: false,
      titleTextStyle: textTheme.titleLarge,
      shape: const Border(bottom: BorderSide(color: AppColors.rule)),
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: AppColors.paperRaised,
      indicatorColor: AppColors.brickSoft,
      surfaceTintColor: AppColors.paperRaised,
      labelTextStyle: WidgetStatePropertyAll(textTheme.labelMedium?.copyWith(fontSize: 14)),
      iconTheme: WidgetStateProperty.resolveWith(
        (states) => IconThemeData(
          color: states.contains(WidgetState.selected) ? AppColors.brick : AppColors.graphiteMuted,
        ),
      ),
    ),
    dividerTheme: const DividerThemeData(color: AppColors.rule, thickness: 1, space: 1),
    listTileTheme: ListTileThemeData(
      contentPadding: const EdgeInsets.symmetric(horizontal: AppSpacing.md),
      minVerticalPadding: AppSpacing.sm,
      titleTextStyle: textTheme.titleMedium?.copyWith(color: AppColors.graphite),
      subtitleTextStyle: textTheme.bodyMedium,
      iconColor: AppColors.graphiteMuted,
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      backgroundColor: AppColors.brick,
      foregroundColor: AppColors.onBrick,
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
        side: const BorderSide(color: AppColors.rule),
        foregroundColor: AppColors.graphite,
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
      fillColor: AppColors.paperRaised,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: const BorderSide(color: AppColors.rule),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: const BorderSide(color: AppColors.rule),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(AppSpacing.radiusSm),
        borderSide: const BorderSide(color: AppColors.brick, width: 2),
      ),
    ),
    segmentedButtonTheme: SegmentedButtonThemeData(
      style: SegmentedButton.styleFrom(
        selectedBackgroundColor: AppColors.brickSoft,
        selectedForegroundColor: AppColors.graphite,
        side: const BorderSide(color: AppColors.rule),
        textStyle: textTheme.labelLarge,
      ),
    ),
    snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
    extensions: [
      AppTextStyles(
        highlightedSubtitle: textTheme.bodyMedium!.copyWith(
          color: AppColors.brick,
          fontWeight: FontWeight.w600,
        ),
        positiveLabel: textTheme.bodyMedium!.copyWith(color: AppColors.green, fontWeight: FontWeight.w600),
        fieldLabel: textTheme.labelLarge!.copyWith(color: AppColors.graphiteMuted),
      ),
    ],
  );
}
