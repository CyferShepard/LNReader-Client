import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

/// Application-wide theme configuration for Light Novel Reader.
///
/// One accent colour is shared by light and dark mode. Surfaces stay neutral,
/// and colour is reserved for state (selection, unread, progress).
class AppTheme {
  AppTheme._();

  /// Accent options offered in Settings › Appearance. The first is the default.
  static const List<Color> accents = [
    Color(0xFFEE5A82), // rose
    Color(0xFF5B8DEF), // blue
    Color(0xFFE8A33D), // amber
    Color(0xFF3FB68B), // green
  ];

  /// Darker shades of each accent, used where the accent sits on a light surface.
  static const List<Color> accentsOnLight = [
    Color(0xFFB3123F),
    Color(0xFF2557C7),
    Color(0xFF9A6200),
    Color(0xFF13805A),
  ];

  // Dark palette
  static const Color darkBackground = Color(0xFF111114);
  static const Color darkSurface = Color(0xFF18181D);
  static const Color darkSurfaceHigh = Color(0xFF1F1F26);
  static const Color darkSurfaceHighest = Color(0xFF26262E);
  static const Color darkOutline = Color(0xFF2C2C35);
  static const Color darkOnSurface = Color(0xFFECECF1);
  static const Color darkMuted = Color(0xFFA0A0AD);

  // Light palette
  static const Color lightBackground = Color(0xFFF7F7F9);
  static const Color lightSurface = Color(0xFFFFFFFF);
  static const Color lightSurfaceHigh = Color(0xFFF0F0F4);
  static const Color lightSurfaceHighest = Color(0xFFE6E6EC);
  static const Color lightOutline = Color(0xFFDADAE2);
  static const Color lightOnSurface = Color(0xFF16161A);
  static const Color lightMuted = Color(0xFF5E5E6A);

  static Color accent(int index) => accents[index.clamp(0, accents.length - 1)];

  static ThemeData getLightTheme({int accentIndex = 0}) {
    final primary = accentsOnLight[accentIndex.clamp(0, accentsOnLight.length - 1)];
    final scheme = ColorScheme.light(
      primary: primary,
      onPrimary: Colors.white,
      primaryContainer: primary.withValues(alpha: 0.12),
      onPrimaryContainer: primary,
      secondaryContainer: primary.withValues(alpha: 0.12),
      onSecondaryContainer: primary,
      secondary: lightMuted,
      onSecondary: Colors.white,
      surface: lightSurface,
      onSurface: lightOnSurface,
      onSurfaceVariant: lightMuted,
      surfaceContainerLowest: lightBackground,
      surfaceContainerLow: lightBackground,
      surfaceContainer: lightBackground,
      surfaceContainerHigh: lightSurfaceHigh,
      surfaceContainerHighest: lightSurfaceHighest,
      outline: lightOutline,
      outlineVariant: lightOutline,
      error: const Color(0xFFC62828),
    );
    return _build(scheme, Brightness.light);
  }

  static ThemeData getDarkTheme({int accentIndex = 0}) {
    final primary = accent(accentIndex);
    final scheme = ColorScheme.dark(
      primary: primary,
      onPrimary: const Color(0xFF1A0A10),
      primaryContainer: Color.alphaBlend(primary.withValues(alpha: 0.18), darkSurface),
      onPrimaryContainer: primary,
      secondaryContainer: Color.alphaBlend(primary.withValues(alpha: 0.18), darkSurface),
      onSecondaryContainer: primary,
      secondary: darkMuted,
      onSecondary: darkBackground,
      surface: darkSurface,
      onSurface: darkOnSurface,
      onSurfaceVariant: darkMuted,
      surfaceContainerLowest: darkBackground,
      surfaceContainerLow: darkBackground,
      surfaceContainer: darkBackground,
      surfaceContainerHigh: darkSurfaceHigh,
      surfaceContainerHighest: darkSurfaceHighest,
      outline: darkOutline,
      outlineVariant: darkOutline,
      error: const Color(0xFFF2808F),
    );
    return _build(scheme, Brightness.dark);
  }

  static ThemeData _build(ColorScheme scheme, Brightness brightness) {
    final base = ThemeData(useMaterial3: true, colorScheme: scheme, brightness: brightness);
    final text = base.textTheme.apply(
      fontFamily: GoogleFonts.inter().fontFamily,
      bodyColor: scheme.onSurface,
      displayColor: scheme.onSurface,
    );
    return base.copyWith(
      scaffoldBackgroundColor: scheme.surfaceContainer,
      canvasColor: scheme.surfaceContainer,
      textTheme: text,
      appBarTheme: AppBarTheme(
        backgroundColor: scheme.surfaceContainer,
        foregroundColor: scheme.onSurface,
        elevation: 0,
        scrolledUnderElevation: 0,
        titleTextStyle: text.titleLarge?.copyWith(fontWeight: FontWeight.w700),
      ),
      dividerTheme: DividerThemeData(color: scheme.outline, space: 1, thickness: 1),
      cardTheme: CardThemeData(
        color: scheme.surface,
        elevation: 0,
        margin: EdgeInsets.zero,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(14),
          side: BorderSide(color: scheme.outline),
        ),
      ),
      chipTheme: ChipThemeData(
        shape: const StadiumBorder(),
        side: BorderSide(color: scheme.outline),
        backgroundColor: Colors.transparent,
        selectedColor: scheme.onSurface,
        labelStyle: text.labelLarge,
        secondaryLabelStyle: text.labelLarge?.copyWith(color: scheme.surfaceContainer),
        showCheckmark: false,
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          minimumSize: const Size(44, 44),
          textStyle: text.labelLarge?.copyWith(fontWeight: FontWeight.w700),
          shape: const StadiumBorder(),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          minimumSize: const Size(44, 40),
          foregroundColor: scheme.onSurface,
          side: BorderSide(color: scheme.outline),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        ),
      ),
      inputDecorationTheme: InputDecorationTheme(
        filled: true,
        fillColor: scheme.surfaceContainerHigh,
        isDense: true,
        contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.outline),
        ),
        focusedBorder: OutlineInputBorder(
          borderRadius: BorderRadius.circular(12),
          borderSide: BorderSide(color: scheme.primary, width: 2),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: scheme.surface,
        indicatorColor: scheme.primaryContainer,
        height: 72,
        labelTextStyle: WidgetStateProperty.resolveWith(
          (states) => text.labelMedium?.copyWith(
            fontWeight: states.contains(WidgetState.selected) ? FontWeight.w600 : FontWeight.w400,
          ),
        ),
      ),
      bottomSheetTheme: BottomSheetThemeData(
        backgroundColor: scheme.surface,
        showDragHandle: true,
        shape: const RoundedRectangleBorder(borderRadius: BorderRadius.vertical(top: Radius.circular(22))),
      ),
      snackBarTheme: const SnackBarThemeData(behavior: SnackBarBehavior.floating),
      // Make the "off" state of switches visible against the dark cards.
      switchTheme: SwitchThemeData(
        thumbColor: WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? null : scheme.onSurfaceVariant),
        trackOutlineColor:
            WidgetStateProperty.resolveWith((s) => s.contains(WidgetState.selected) ? null : scheme.onSurfaceVariant),
      ),
      // Lift dropdown menus off the page; the default surface blends into the dark background.
      menuTheme: MenuThemeData(
        style: MenuStyle(
          backgroundColor: WidgetStatePropertyAll(scheme.surfaceContainerHigh),
          side: WidgetStatePropertyAll(BorderSide(color: scheme.outline)),
        ),
      ),
    );
  }

  /// Check if dark mode is currently active
  static bool isDarkMode(BuildContext context) {
    return Theme.of(context).brightness == Brightness.dark;
  }

  /// Get surface container color based on theme
  static Color getSurfaceContainerColor(BuildContext context) {
    return Theme.of(context).colorScheme.surfaceContainer;
  }
}

/// Reading surfaces, independent of the app theme.
enum ReaderTheme { paper, sepia, night, black }

class ReaderPalette {
  final Color background;
  final Color bar;
  final Color sheet;
  final Color text;
  final Color muted;
  final Color line;
  final Brightness brightness;

  const ReaderPalette({
    required this.background,
    required this.bar,
    required this.sheet,
    required this.text,
    required this.muted,
    required this.line,
    required this.brightness,
  });

  static ReaderPalette of(ReaderTheme theme) {
    switch (theme) {
      case ReaderTheme.paper:
        return const ReaderPalette(
          background: Color(0xFFFBFAF7),
          bar: Color(0xFFF3F1EC),
          sheet: Color(0xFFFFFFFF),
          text: Color(0xFF1E1D1A),
          muted: Color(0xFF62605A),
          line: Color(0xFFE2DED5),
          brightness: Brightness.light,
        );
      case ReaderTheme.sepia:
        return const ReaderPalette(
          background: Color(0xFFF4ECD8),
          bar: Color(0xFFECE2CA),
          sheet: Color(0xFFF8F1E0),
          text: Color(0xFF3B2F22),
          muted: Color(0xFF6E5F4B),
          line: Color(0xFFDCCFB2),
          brightness: Brightness.light,
        );
      case ReaderTheme.night:
        return const ReaderPalette(
          background: Color(0xFF141417),
          bar: Color(0xFF1A1A1F),
          sheet: Color(0xFF1E1E24),
          text: Color(0xFFD9D9E0),
          muted: Color(0xFF9A9AA6),
          line: Color(0xFF2A2A32),
          brightness: Brightness.dark,
        );
      case ReaderTheme.black:
        return const ReaderPalette(
          background: Color(0xFF000000),
          bar: Color(0xFF0A0A0A),
          sheet: Color(0xFF121212),
          text: Color(0xFFC4C4C4),
          muted: Color(0xFF8E8E8E),
          line: Color(0xFF262626),
          brightness: Brightness.dark,
        );
    }
  }

  static String label(ReaderTheme theme) {
    switch (theme) {
      case ReaderTheme.paper:
        return 'Paper';
      case ReaderTheme.sepia:
        return 'Sepia';
      case ReaderTheme.night:
        return 'Night';
      case ReaderTheme.black:
        return 'Black';
    }
  }
}
