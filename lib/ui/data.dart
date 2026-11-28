import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/favouriteWithNovelMeta.dart';
import 'package:light_novel_reader_client/models/favouritesWithChapterMeta.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/ui/screens/details_screen.dart';

/// Client-side derivations over data the API already returns.
class LibraryData {
  LibraryData._();

  /// Name of the category new favourites go into.
  static String get defaultCategory {
    final cats = uiController.categories;
    if (cats.any((c) => c.name == 'Favourites')) return 'Favourites';
    return cats.isNotEmpty ? cats.first.name : 'Favourites';
  }

  /// Category names in server order. There is no synthetic "All" category.
  static List<String> get categoryNames {
    final cats = [...uiController.categories]..sort((a, b) => a.position.compareTo(b.position));
    final names = cats.map((c) => c.name).toList();
    if (names.isEmpty) names.add('Favourites');
    return names;
  }

  static String get selectedCategory {
    final names = categoryNames;
    final sel = uiController.selectedCategory;
    return names.contains(sel) ? sel : names.first;
  }

  /// Favourites shown under [category]. Novels saved without a category are
  /// shown under the default category so nothing is hidden.
  static List<FavouriteWithNovelMeta> favouritesIn(String category, {String query = '', bool unreadOnly = false}) {
    final q = query.toLowerCase();
    final fallback = defaultCategory;
    return favouritesController.favourites.where((f) {
      final inCat = f.categories.contains(category) || (f.categories.isEmpty && category == fallback);
      if (!inCat) return false;
      if (unreadOnly && unreadCount(f) == 0) return false;
      if (q.isEmpty) return true;
      return f.title.toLowerCase().contains(q) || f.author.toLowerCase().contains(q);
    }).toList();
  }

  static int countIn(String category) => favouritesIn(category).length;

  static int unreadCount(FavouriteWithNovelMeta f) => (f.chapterCount - f.readCount).clamp(0, 1 << 30);

  static double progress(FavouriteWithNovelMeta f) => f.chapterCount == 0 ? 0 : f.readCount / f.chapterCount;

  /// Latest history entry per novel, newest first (the API already returns one per novel).
  static List<History> get continueReading {
    final list = historyController.history.where((h) => h.novel != null).toList();
    list.sort((a, b) => b.lastRead.compareTo(a.lastRead));
    return list;
  }

  static History? historyFor(String novelUrl, String source) {
    return historyController.history.firstWhereOrNull((h) => h.chapter.novelUrl == novelUrl && h.source == source);
  }

  /// A chapter in Updates counts as new when it comes after the last chapter
  /// you opened for that novel.
  static bool isUpdateUnread(FavouriteWitChapterMeta u) {
    final h = historyFor(u.chapter.novelUrl, u.chapter.source);
    if (h == null) return true;
    return u.chapter.index > h.chapter.index;
  }

  static int get unreadUpdates => updatesController.updates.where(isUpdateUnread).length;

  static FavouriteWithNovelMeta? favourite(String url, String source) =>
      favouritesController.favourites.firstWhereOrNull((f) => f.url == url && f.source == source);
}

/// Opens a novel's details screen.
Future<void> openNovel(
  BuildContext context, {
  required String url,
  required String source,
  List<String>? categories,
  Map<String, dynamic>? additionalProps,
  bool cacheable = true,
}) async {
  apiController.clearDetails();
  apiController.currentSource = source;
  apiController.fetchDetails(
    url,
    source: source,
    canCacheChapters: cacheable,
    canCacheNovel: cacheable,
    categories: categories ?? LibraryData.favourite(url, source)?.categories,
    additionalProps: additionalProps,
  );
  await Navigator.of(context).push(
    MaterialPageRoute(builder: (_) => DetailsScreen(source: source)),
  );
  // Refresh derived counts when coming back.
  favouritesController.getFavourites(suppressLoader: true);
  historyController.getHistory();
}
