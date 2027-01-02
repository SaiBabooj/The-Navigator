import 'package:material_ui/material_ui.dart';

import 'colors.dart';

/// Typography tuned for glance-readability while riding:
/// Bebas Neue for display headers, Rajdhani for UI text, Cinzel for antique accents.
abstract final class NavTypography {
  static const display = 'BebasNeue';
  static const body = 'Rajdhani';
  static const accent = 'Cinzel';

  static const TextStyle displayLarge = TextStyle(
    fontFamily: display,
    fontSize: 44,
    letterSpacing: 1.5,
    height: 1.05,
    color: NavColors.sepiaInk,
  );

  static const TextStyle displayMedium = TextStyle(
    fontFamily: display,
    fontSize: 32,
    letterSpacing: 1.2,
    height: 1.1,
    color: NavColors.sepiaInk,
  );

  static const TextStyle displaySmall = TextStyle(
    fontFamily: display,
    fontSize: 24,
    letterSpacing: 1.0,
    height: 1.15,
    color: NavColors.sepiaInk,
  );

  static const TextStyle accentTitle = TextStyle(
    fontFamily: accent,
    fontSize: 18,
    fontWeight: FontWeight.w600,
    letterSpacing: 2.0,
    color: NavColors.sepiaInk,
  );

  static const TextStyle accentLabel = TextStyle(
    fontFamily: accent,
    fontSize: 12,
    fontWeight: FontWeight.w500,
    letterSpacing: 3.0,
    color: NavColors.sepiaInkSoft,
  );

  static const TextStyle bodyLarge = TextStyle(
    fontFamily: body,
    fontSize: 20,
    fontWeight: FontWeight.w500,
    height: 1.3,
    color: NavColors.sepiaInk,
  );

  static const TextStyle bodyMedium = TextStyle(
    fontFamily: body,
    fontSize: 17,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: NavColors.sepiaInk,
  );

  static const TextStyle bodySmall = TextStyle(
    fontFamily: body,
    fontSize: 15,
    fontWeight: FontWeight.w500,
    height: 1.35,
    color: NavColors.sepiaInkSoft,
  );

  static const TextStyle labelLarge = TextStyle(
    fontFamily: body,
    fontSize: 18,
    fontWeight: FontWeight.w700,
    letterSpacing: 1.0,
    color: NavColors.sepiaInk,
  );

  static const TextStyle labelMedium = TextStyle(
    fontFamily: body,
    fontSize: 15,
    fontWeight: FontWeight.w600,
    letterSpacing: 0.8,
    color: NavColors.sepiaInk,
  );

  static const TextStyle caption = TextStyle(
    fontFamily: body,
    fontSize: 13,
    fontWeight: FontWeight.w500,
    letterSpacing: 0.6,
    color: NavColors.sepiaInkFaint,
  );
}
