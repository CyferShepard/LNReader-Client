import 'package:flutter/material.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:universal_platform/universal_platform.dart';

/// Window size classes used by the redesigned UI.
///
/// compact  < 600 px wide: bottom navigation, single column.
/// medium   600–999 px: navigation rail, single or two columns.
/// expanded ≥ 1000 px: sidebar, two-pane screens.
enum WindowSize { compact, medium, expanded }

extension WindowSizeContext on BuildContext {
  WindowSize get windowSize {
    final mode = uiController.layoutMode;
    if (mode == 'compact') return WindowSize.compact;
    final width = MediaQuery.sizeOf(this).width;
    if (mode == 'wide') return width >= 600 ? WindowSize.expanded : WindowSize.compact;
    if (width < 600) return WindowSize.compact;
    if (width < 1000) return WindowSize.medium;
    return WindowSize.expanded;
  }

  bool get isCompact => windowSize == WindowSize.compact;
  bool get isExpanded => windowSize == WindowSize.expanded;
}

/// Offline downloads are an Android-only feature.
bool get offlineSupported => UniversalPlatform.isAndroid;

/// Convenience accessors for the neutral palette.
extension Palette on BuildContext {
  ColorScheme get colors => Theme.of(this).colorScheme;
  TextTheme get text => Theme.of(this).textTheme;
}
