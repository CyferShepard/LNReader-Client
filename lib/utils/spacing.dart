import 'package:flutter/material.dart';

/// Consistent spacing tokens based on an 8-point grid system.
///
/// Use these constants throughout the app to maintain visual consistency
/// in padding, margins, and gaps between elements.
class Spacing {
  Spacing._();

  // =========================================================================
  // Spacing Values (in pixels)
  // =========================================================================

  /// Extra extra small spacing - 2px
  static const double xxs = 2.0;

  /// Extra small spacing - 4px (tight spacing between related elements)
  static const double xs = 4.0;

  /// Small spacing - 8px (default small spacing)
  static const double sm = 8.0;

  /// Medium spacing - 16px (default section spacing)
  static const double md = 16.0;

  /// Large spacing - 24px (section separators)
  static const double lg = 24.0;

  /// Extra large spacing - 32px (major section breaks)
  static const double xl = 32.0;

  /// Extra extra large spacing - 48px (page-level spacing)
  static const double xxl = 48.0;

  /// Extra extra extra large spacing - 64px (hero sections)
  static const double xxxl = 64.0;

  // =========================================================================
  // Pre-built Insets
  // =========================================================================

  /// Default card padding
  static const EdgeInsets cardPadding = EdgeInsets.all(Spacing.md);

  /// Page padding for mobile
  static const EdgeInsets pagePaddingMobile = EdgeInsets.symmetric(
    horizontal: Spacing.md,
    vertical: Spacing.md,
  );

  /// Page padding for tablet/desktop
  static const EdgeInsets pagePaddingDesktop = EdgeInsets.symmetric(
    horizontal: Spacing.lg,
    vertical: Spacing.lg,
  );

  /// List item padding
  static const EdgeInsets listItemPadding = EdgeInsets.symmetric(
    horizontal: Spacing.md,
    vertical: Spacing.xs,
  );

  /// Input field padding
  static const EdgeInsets inputPadding = EdgeInsets.symmetric(
    horizontal: Spacing.md,
    vertical: Spacing.sm,
  );

  /// Empty state padding
  static const EdgeInsets emptyStatePadding = EdgeInsets.all(Spacing.xl);
}

// Convenience aliases for common usage patterns
const kSpacingXS = Spacing.xs;
const kSpacingSM = Spacing.sm;
const kSpacingMD = Spacing.md;
const kSpacingLG = Spacing.lg;
const kSpacingXL = Spacing.xl;
const kSpacingXXL = Spacing.xxl;
