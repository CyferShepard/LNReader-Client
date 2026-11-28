import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/controller/favourites_controller.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/categories.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/utils/env_loader.dart'
    if (dart.library.js_interop) 'package:light_novel_reader_client/utils/env_loader_web.dart';
import 'package:shared_preferences/shared_preferences.dart';

class UIController extends GetxController {
  /// Selected top-level destination (see AppDestination in ui/shell/app_shell.dart).
  final _selectedTab = 0.obs;
  int get selectedTab => _selectedTab.value;
  set selectedTab(int value) => _selectedTab.value = value;

  /// Accent colour index into AppTheme.accents.
  final _accentIndex = 0.obs;
  int get accentIndex => _accentIndex.value;
  set accentIndex(int value) {
    _accentIndex.value = value;
    saveUISettings();
  }

  /// 'auto' picks the layout from the window width; 'compact' forces the phone
  /// layout; 'wide' forces the desktop layout.
  final _layoutMode = 'auto'.obs;
  String get layoutMode => _layoutMode.value;
  set layoutMode(String value) {
    _layoutMode.value = value;
    forceMobileLayout.value = value == 'compact';
    saveUISettings();
  }

  /// Library presentation.
  final _libraryGrid = true.obs;
  bool get libraryGrid => _libraryGrid.value;
  set libraryGrid(bool value) {
    _libraryGrid.value = value;
    saveUISettings();
  }

  final _libraryUnreadOnly = false.obs;
  bool get libraryUnreadOnly => _libraryUnreadOnly.value;
  set libraryUnreadOnly(bool value) => _libraryUnreadOnly.value = value;

  /// Selected library category name. Empty means "first category".
  final _selectedCategory = ''.obs;
  String get selectedCategory => _selectedCategory.value;
  set selectedCategory(String value) {
    _selectedCategory.value = value;
    saveUISettings();
  }

  // Reader preferences (stored on this device only).
  final _readerTheme = ReaderTheme.night.obs;
  ReaderTheme get readerTheme => _readerTheme.value;
  set readerTheme(ReaderTheme value) {
    _readerTheme.value = value;
    saveUISettings();
  }

  final _readerSerif = true.obs;
  bool get readerSerif => _readerSerif.value;
  set readerSerif(bool value) {
    _readerSerif.value = value;
    saveUISettings();
  }

  final _readerJustify = false.obs;
  bool get readerJustify => _readerJustify.value;
  set readerJustify(bool value) {
    _readerJustify.value = value;
    saveUISettings();
  }

  /// Maximum text column width on wide screens, in logical pixels.
  final _readerColumnWidth = 680.0.obs;
  double get readerColumnWidth => _readerColumnWidth.value;
  set readerColumnWidth(double value) {
    _readerColumnWidth.value = value;
    saveUISettings();
  }

  final _volumeKeyPaging = true.obs;
  bool get volumeKeyPaging => _volumeKeyPaging.value;
  set volumeKeyPaging(bool value) {
    _volumeKeyPaging.value = value;
    saveUISettings();
  }

  final _pinnedSources = <String>[].obs;
  List<String> get pinnedSources => _pinnedSources.toList();
  void togglePinnedSource(String name) {
    if (_pinnedSources.contains(name)) {
      _pinnedSources.remove(name);
    } else {
      _pinnedSources.add(name);
    }
    saveUISettings();
  }

  final _recentSearches = <String>[].obs;
  List<String> get recentSearches => _recentSearches.toList();
  void addRecentSearch(String query) {
    final q = query.trim();
    if (q.isEmpty) return;
    _recentSearches.remove(q);
    _recentSearches.insert(0, q);
    if (_recentSearches.length > 8) _recentSearches.removeRange(8, _recentSearches.length);
    saveUISettings();
  }

  void clearRecentSearches() {
    _recentSearches.clear();
    saveUISettings();
  }
  final RxSet<int> selectedChapters = <int>{}.obs;
  final _multiSelectMode = false.obs;
  bool get multiSelectMode => _multiSelectMode.value;

  final _categories = <Categories>[].obs;
  List<Categories> get categories => _categories.toList();
  set categories(List<Categories> value) {
    _categories.value = value;
  }

  final _isCategoriesLoading = false.obs;
  bool get isCategoriesLoading => _isCategoriesLoading.value;
  set isCategoriesLoading(bool value) {
    _isCategoriesLoading.value = value;
  }

  final _settingsPage = 'main'.obs;
  String get settingsPage => _settingsPage.value;
  set settingsPage(String value) {
    _settingsPage.value = value;
  }

  final _searchPage = 'sources'.obs;
  String get searchPage => _searchPage.value;
  set searchPage(String value) {
    _searchPage.value = value;
  }

  final _isSubSearch = false.obs;
  bool get isSubSearch => _isSubSearch.value;
  set isSubSearch(bool value) {
    _isSubSearch.value = value;
  }

  final _fontSize = 18.0.obs;
  double get fontSize => _fontSize.value;
  set fontSize(double value) {
    if (value < 10 || value > 30) {
      throw Exception('Font size must be between 10 and 30');
    }
    _fontSize.value = value;
    saveUISettings();
  }

  final _fontColor = 0.obs;
  int get fontColor => _fontColor.value;
  set fontColor(int value) {
    _fontColor.value = value;
    saveUISettings();
  }

  final _lineHeight = 1.5.obs;
  double get lineHeight => _lineHeight.value;
  set lineHeight(double value) {
    if (value < 1.0 || value > 3.0) {
      throw Exception('Line height must be between 1.0 and 3.0');
    }
    _lineHeight.value = value;
    saveUISettings();
  }

  final _hasUpdates = false.obs;
  bool get hasUpdates => _hasUpdates.value;
  set hasUpdates(bool value) {
    _hasUpdates.value = value;
  }

  final _initialDataLoaded = false.obs;
  bool get initialDataLoaded => _initialDataLoaded.value;
  void markInitialDataLoaded() => _initialDataLoaded.value = true;
  void resetInitialDataLoaded() => _initialDataLoaded.value = false;

  final _allowChangeServerOnError = true.obs;
  bool get allowChangeServerOnError => _allowChangeServerOnError.value;
  set allowChangeServerOnError(bool value) {
    _allowChangeServerOnError.value = value;
  }

  void setPage(int index) {
    selectedTab = index < 0 ? 0 : index;
  }

  Future<void> saveUISettings() async {
    final prefs = await SharedPreferences.getInstance();
    prefs.setString(
        'uiSettings',
        jsonEncode({
          'fontSize': fontSize,
          'lineHeight': lineHeight,
          'fontColor': fontColor,
          'darkMode': themeMode.value == ThemeMode.dark,
          'themeMode': themeMode.value.name,
          'accentIndex': accentIndex,
          'layoutMode': layoutMode,
          'libraryGrid': libraryGrid,
          'selectedCategory': selectedCategory,
          'readerTheme': readerTheme.name,
          'readerSerif': readerSerif,
          'readerJustify': readerJustify,
          'readerColumnWidth': readerColumnWidth,
          'volumeKeyPaging': volumeKeyPaging,
          'pinnedSources': pinnedSources,
          'recentSearches': recentSearches,
          'favouritesSortOrder': favouritesController.sortOrder.index,
          'favouritesSortAsc': favouritesController.sortAsc,
          'chapterSortOrder': apiController.sortAsc,
          'forceMobileLayout': forceMobileLayout.value,
        }));
  }

  void setThemeMode(ThemeMode mode) {
    themeMode.value = mode;
    saveUISettings();
  }

  toggleDarkMode() {
    if (themeMode.value == ThemeMode.dark) {
      themeMode.value = ThemeMode.light;
    } else {
      themeMode.value = ThemeMode.dark;
    }
    saveUISettings();
  }

  toggleForceMobileLayout() {
    layoutMode = forceMobileLayout.value ? 'auto' : 'compact';
  }

  Future<void> getCategories() async {
    isCategoriesLoading = true;
    await client.getCategories().then((value) {
      _categories.value = value;
    }).catchError((error) {
      print('Error fetching categories: $error');
    });
    isCategoriesLoading = false;
  }

  Future<void> addCategory(String name) async {
    isCategoriesLoading = true;
    await client.addCategory(name).then((value) {
      if (value == true) {
        getCategories(); // Refresh categories after adding
      }
    }).catchError((error) {
      print('Error adding category: $error');
    });
    isCategoriesLoading = false;
  }

  Future<void> deleteCategory(String name) async {
    isCategoriesLoading = true;
    await client.deleteCategory(name).then((value) async {
      if (value == true) {
        await getCategories(); // Refresh categories after deletion
        await favouritesController.getFavourites(); // Refresh favourites after deletion
      }
    }).catchError((error) {
      print('Error deleting category: $error');
    });
    isCategoriesLoading = false;
  }

  Future<void> loadUISettings() async {
    final prefs = await SharedPreferences.getInstance();

    final settings = prefs.getString('uiSettings');
    if (settings != null) {
      final data = jsonDecode(settings);
      fontSize = data['fontSize']?.toDouble() ?? 18.0;
      lineHeight = data['lineHeight']?.toDouble() ?? 1.5;
      fontColor = data['fontColor'] ?? 0; // Default to 0 if not set
      if (data['darkMode'] != null) {
        themeMode.value = data['darkMode'] ? ThemeMode.dark : ThemeMode.light;
      } else {
        themeMode.value = ThemeMode.dark; // Default to system theme
      }
      favouritesController.sortOrder = SortBy.values[data['favouritesSortOrder'] ?? 0];
      favouritesController.sortAsc = data['favouritesSortAsc'] ?? true;
      apiController.sortAsc = data['chapterSortOrder'] ?? true;
      if (data['themeMode'] is String) {
        themeMode.value = ThemeMode.values.firstWhere((m) => m.name == data['themeMode'], orElse: () => ThemeMode.dark);
      }
      _accentIndex.value = (data['accentIndex'] as int?) ?? 0;
      _layoutMode.value = data['layoutMode'] as String? ?? ((data['forceMobileLayout'] == true) ? 'compact' : 'auto');
      forceMobileLayout.value = _layoutMode.value == 'compact';
      _libraryGrid.value = data['libraryGrid'] as bool? ?? true;
      _selectedCategory.value = data['selectedCategory'] as String? ?? '';
      _readerTheme.value =
          ReaderTheme.values.firstWhere((t) => t.name == data['readerTheme'], orElse: () => ReaderTheme.night);
      _readerSerif.value = data['readerSerif'] as bool? ?? true;
      _readerJustify.value = data['readerJustify'] as bool? ?? false;
      _readerColumnWidth.value = (data['readerColumnWidth'] as num?)?.toDouble() ?? 680.0;
      _volumeKeyPaging.value = data['volumeKeyPaging'] as bool? ?? true;
      _pinnedSources.value = ((data['pinnedSources'] as List?) ?? []).map((e) => e.toString()).toList();
      _recentSearches.value = ((data['recentSearches'] as List?) ?? []).map((e) => e.toString()).toList();
    } else {
      // Set default values if no settings are found
      fontSize = 18.0;
      lineHeight = 1.5;
      fontColor = 0; // Default to 0 if not set
    }

    allowChangeServerOnError = allowChangeServerFromEnv();
  }

  void toggleChapterSelection(int index) {
    if (selectedChapters.contains(index)) {
      selectedChapters.remove(index);
    } else {
      selectedChapters.add(index);
    }
    _multiSelectMode.value = selectedChapters.isNotEmpty;
  }

  void clearChapterSelection() {
    selectedChapters.clear();
    _multiSelectMode.value = false;
  }

  void selectAllChapters(int totalChapters) {
    selectedChapters.addAll(List.generate(totalChapters, (i) => i + 1));
    _multiSelectMode.value = true;
  }
}
