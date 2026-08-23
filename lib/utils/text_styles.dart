import 'package:flutter/material.dart';

/// Consistent text style tokens for the application.
///
/// Provides a type scale that follows Material Design 3 principles,
/// ensuring visual hierarchy and readability across all screens.
class TextStyles {
  TextStyles._();

  // =========================================================================
  // Display Styles (Hero text, rare use)
  // =========================================================================

  /// Display Large - 57px/64px - Page hero titles (rare)
  static TextStyle displayLarge(BuildContext context) =>
      Theme.of(context).textTheme.displayLarge ??
      const TextStyle(
        fontSize: 57,
        height: 64 / 57,
        fontWeight: FontWeight.w400,
      );

  /// Display Medium - 45px/52px - Section hero titles
  static TextStyle displayMedium(BuildContext context) =>
      Theme.of(context).textTheme.displayMedium ??
      const TextStyle(
        fontSize: 45,
        height: 52 / 45,
        fontWeight: FontWeight.w400,
      );

  /// Display Small - 36px/44px - Major section headers
  static TextStyle displaySmall(BuildContext context) =>
      Theme.of(context).textTheme.displaySmall ??
      const TextStyle(
        fontSize: 36,
        height: 44 / 36,
        fontWeight: FontWeight.w600,
      );

  // =========================================================================
  // Headline Styles (Section headers)
  // =========================================================================

  /// Headline Large - 32px/40px - Page titles on desktop
  static TextStyle headlineLarge(BuildContext context) =>
      Theme.of(context).textTheme.headlineLarge ??
      const TextStyle(
        fontSize: 32,
        height: 40 / 32,
        fontWeight: FontWeight.w600,
      );

  /// Headline Medium - 28px/36px - Section headers
  static TextStyle headlineMedium(BuildContext context) =>
      Theme.of(context).textTheme.headlineMedium ??
      const TextStyle(
        fontSize: 28,
        height: 36 / 28,
        fontWeight: FontWeight.w600,
      );

  /// Headline Small - 24px/32px - Card titles, dialog titles
  static TextStyle headlineSmall(BuildContext context) =>
      Theme.of(context).textTheme.headlineSmall ??
      const TextStyle(
        fontSize: 24,
        height: 32 / 24,
        fontWeight: FontWeight.w600,
      );

  // =========================================================================
  // Title Styles (Subsections, navigation)
  // =========================================================================

  /// Title Large - 22px/28px - Subsection headers
  static TextStyle titleLarge(BuildContext context) =>
      Theme.of(context).textTheme.titleLarge ??
      const TextStyle(
        fontSize: 22,
        height: 28 / 22,
        fontWeight: FontWeight.w600,
      );

  /// Title Medium - 18px/24px - Expandable section headers
  static TextStyle titleMedium(BuildContext context) =>
      Theme.of(context).textTheme.titleMedium ??
      const TextStyle(
        fontSize: 18,
        height: 24 / 18,
        fontWeight: FontWeight.w600,
      );

  /// Title Small - 16px/20px - Card subtitles
  static TextStyle titleSmall(BuildContext context) =>
      Theme.of(context).textTheme.titleSmall ??
      const TextStyle(
        fontSize: 16,
        height: 20 / 16,
        fontWeight: FontWeight.w600,
      );

  // =========================================================================
  // Body Styles (Main content)
  // =========================================================================

  /// Body Large - 16px/24px - Main paragraph text
  static TextStyle bodyLarge(BuildContext context) =>
      Theme.of(context).textTheme.bodyLarge ??
      const TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w400,
      );

  /// Body Medium - 14px/20px - Secondary text, descriptions
  static TextStyle bodyMedium(BuildContext context) =>
      Theme.of(context).textTheme.bodyMedium ??
      const TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w400,
      );

  /// Body Small - 12px/16px - Tertiary text, captions
  static TextStyle bodySmall(BuildContext context) =>
      Theme.of(context).textTheme.bodySmall ??
      const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w400,
      );

  // =========================================================================
  // Label Styles (Buttons, actionable elements)
  // =========================================================================

  /// Label Large - 16px/24px - Button text, large actionable items
  static TextStyle labelLarge(BuildContext context) =>
      Theme.of(context).textTheme.labelLarge ??
      const TextStyle(
        fontSize: 16,
        height: 24 / 16,
        fontWeight: FontWeight.w500,
      );

  /// Label Medium - 14px/20px - Badge text, medium actionable items
  static TextStyle labelMedium(BuildContext context) =>
      Theme.of(context).textTheme.labelMedium ??
      const TextStyle(
        fontSize: 14,
        height: 20 / 14,
        fontWeight: FontWeight.w500,
      );

  /// Label Small - 12px/16px - Chip text, small labels
  static TextStyle labelSmall(BuildContext context) =>
      Theme.of(context).textTheme.labelSmall ??
      const TextStyle(
        fontSize: 12,
        height: 16 / 12,
        fontWeight: FontWeight.w500,
      );

  // =========================================================================
  // Common Modifiers
  // =========================================================================

  /// Bold variant modifier
  static TextStyle bold(TextStyle base) => base.copyWith(fontWeight: FontWeight.bold);

  /// Semi-bold variant modifier
  static TextStyle semiBold(TextStyle base) => base.copyWith(fontWeight: FontWeight.w600);

  /// Medium variant modifier
  static TextStyle medium(TextStyle base) => base.copyWith(fontWeight: FontWeight.w500);

  /// Regular variant modifier
  static TextStyle regular(TextStyle base) => base.copyWith(fontWeight: FontWeight.w400);

  /// Italic variant modifier
  static TextStyle italic(TextStyle base) => base.copyWith(fontStyle: FontStyle.italic);
}
