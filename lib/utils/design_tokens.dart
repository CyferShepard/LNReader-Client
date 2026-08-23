import 'package:flutter/material.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';

/// Visual design tokens for consistent styling across the application.
class DesignTokens {
  DesignTokens._();

  // =========================================================================
  // Border Radius Tokens
  // =========================================================================

  static const double radiusXs = 2.0;
  static const double radiusSm = 4.0;
  static const double radiusMd = 8.0;
  static const double radiusLg = 12.0;
  static const double radiusXl = 16.0;
  static const double radiusXxl = 24.0;
  static const double radiusFull = 9999.0;

  // =========================================================================
  // Pre-built Border Radius Values
  // =========================================================================

  static const BorderRadius radiusSmall = BorderRadius.all(Radius.circular(radiusSm));
  static const BorderRadius radiusMedium = BorderRadius.all(Radius.circular(radiusMd));
  static const BorderRadius radiusLarge = BorderRadius.all(Radius.circular(radiusLg));
  static const BorderRadius radiusExtraLarge = BorderRadius.all(Radius.circular(radiusXl));
  static const BorderRadius radiusPill = BorderRadius.all(Radius.circular(radiusFull));

  // =========================================================================
  // Elevation Tokens
  // =========================================================================

  static const double elevationNone = 0.0;
  static const double elevationSm = 1.0;
  static const double elevationMd = 2.0;
  static const double elevationLg = 4.0;
  static const double elevationXl = 8.0;

  static Color surfaceElevatedLight(BuildContext context) => Colors.white.withValues(alpha: 0.95);
  static Color surfaceElevatedDark(BuildContext context) => const Color(0xFF2D2A3E).withValues(alpha: 0.95);

  static Color getSurfaceElevated(BuildContext context) =>
      AppTheme.isDarkMode(context) ? surfaceElevatedDark(context) : surfaceElevatedLight(context);

  // =========================================================================
  // Shadow Definitions
  // =========================================================================

  static BoxShadow get shadowSm => const BoxShadow(
        color: Color(0x0C000000),
        blurRadius: 4,
        offset: Offset(0, 2),
      );

  static BoxShadow get shadowMd => const BoxShadow(
        color: Color(0x0C000000),
        blurRadius: 8,
        offset: Offset(0, 4),
      );

  static BoxShadow get shadowLg => const BoxShadow(
        color: Color(0x1A000000),
        blurRadius: 16,
        offset: Offset(0, 8),
      );

  static BoxShadow getShadow(double elevation) {
    if (elevation <= elevationSm) return shadowSm;
    if (elevation <= elevationMd) return shadowMd;
    return shadowLg;
  }
}
