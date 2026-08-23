import 'package:flex_color_scheme/flex_color_scheme.dart';
import 'package:flutter/material.dart';

/// Application-wide theme configuration for Light Novel Reader.
class AppTheme {
  AppTheme._();

  // =========================================================================
  // Original Color Palette (preserved from before)
  // =========================================================================

  /// Light theme primary - dark blue
  static const Color lightPrimary = Color(0xFF375778);

  /// Light theme secondary - gray
  static const Color lightSecondary = Color(0xFF8B8B8B);

  /// Light theme surface
  static const Color lightSurface = Color(0xFFEEEEEE);

  /// Light theme surface container
  static const Color lightSurfaceContainer = Color(0xFFF5F5F5);

  /// Dark theme primary - pink red
  static const Color darkPrimary = Color(0xFFC90F4D);

  /// Dark theme secondary - warm beige
  static const Color darkSecondary = Color(0xFFEBD4CB);

  /// Dark theme surface
  static const Color darkSurface = Color.fromARGB(255, 40, 40, 40);

  /// Dark theme surface container
  static const Color darkSurfaceContainer = Color.fromARGB(255, 25, 25, 25);

  /// Dark theme onSurfaceVariant
  static const Color darkOnSurfaceVariant = Color(0xFFA8A8A8);

  /// Light theme onSurfaceVariant
  static const Color lightOnSurfaceVariant = Color(0xFF4F4F4F);

  // =========================================================================
  // Theme Data
  // =========================================================================

  /// Light theme configuration
  static getLightTheme() {
    return FlexThemeData.light(
      colorScheme: const ColorScheme.light(
        primary: lightPrimary,
        secondary: lightSecondary,
        surface: lightSurface,
        surfaceContainer: lightSurfaceContainer,
        onSurfaceVariant: lightOnSurfaceVariant,
      ),
      useMaterial3: true,
      appBarStyle: FlexAppBarStyle.primary,
      appBarBackground: lightSurface,
      appBarElevation: 0,
    );
  }

  /// Dark theme configuration
  static getDarkTheme() {
    return FlexThemeData.dark(
      colorScheme: const ColorScheme.dark(
        primary: darkPrimary,
        secondary: darkSecondary,
        surface: darkSurface,
        surfaceContainer: darkSurfaceContainer,
        onSurfaceVariant: darkOnSurfaceVariant,
      ),
      useMaterial3: true,
      appBarStyle: FlexAppBarStyle.primary,
      appBarBackground: darkSurfaceContainer,
      appBarElevation: 0,
    );
  }

  /// Check if dark mode is currently active
  static bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  /// Get surface container color based on theme
  static Color getSurfaceContainerColor(BuildContext context) {
    return isDarkMode(context) ? darkSurfaceContainer : lightSurfaceContainer;
  }
}
