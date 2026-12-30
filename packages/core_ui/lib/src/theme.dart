import 'package:material_ui/material_ui.dart';

import 'colors.dart';
import 'typography.dart';

abstract final class NavTheme {
  static ThemeData light() {
    const scheme = ColorScheme(
      brightness: Brightness.light,
      primary: NavColors.sepiaInk,
      onPrimary: NavColors.parchmentLight,
      secondary: NavColors.ochreDeep,
      onSecondary: NavColors.parchmentLight,
      error: NavColors.rust,
      onError: NavColors.parchmentLight,
      surface: NavColors.parchmentLight,
      onSurface: NavColors.sepiaInk,
    );

    final base = ThemeData(
      useMaterial3: true,
      colorScheme: scheme,
      scaffoldBackgroundColor: NavColors.parchment,
      fontFamily: NavTypography.body,
    );

    return base.copyWith(
      appBarTheme: const AppBarTheme(
        backgroundColor: NavColors.parchment,
        foregroundColor: NavColors.sepiaInk,
        elevation: 0,
        scrolledUnderElevation: 0,
        centerTitle: true,
        titleTextStyle: NavTypography.displaySmall,
        iconTheme: IconThemeData(color: NavColors.sepiaInk, size: 28),
      ),
      textTheme: base.textTheme.copyWith(
        displayLarge: NavTypography.displayLarge,
        displayMedium: NavTypography.displayMedium,
        displaySmall: NavTypography.displaySmall,
        headlineSmall: NavTypography.accentTitle,
        titleLarge: NavTypography.labelLarge,
        titleMedium: NavTypography.labelMedium,
        bodyLarge: NavTypography.bodyLarge,
        bodyMedium: NavTypography.bodyMedium,
        bodySmall: NavTypography.bodySmall,
        labelSmall: NavTypography.caption,
      ),
      dividerTheme: const DividerThemeData(
        color: NavColors.inkLine,
        thickness: 1,
        space: 1,
      ),
      splashFactory: InkRipple.splashFactory,
      highlightColor: NavColors.inkLine,
      textSelectionTheme: const TextSelectionThemeData(
        cursorColor: NavColors.sepiaInk,
        selectionColor: NavColors.ochre,
        selectionHandleColor: NavColors.sepiaInk,
      ),
    );
  }
}
