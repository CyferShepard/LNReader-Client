import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/components/segmented_badge_row.dart';
import 'package:light_novel_reader_client/controller/favourites_controller.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/favouriteWithNovelMeta.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/updates_screen.dart';
import 'package:light_novel_reader_client/ui/shell/app_shell.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

class LibraryScreen extends StatefulWidget {
  const LibraryScreen({super.key});

  @override
  State<LibraryScreen> createState() => _LibraryScreenState();
}

class _LibraryScreenState extends State<LibraryScreen> {
  final _search = TextEditingController();
  bool _searching = false;

  Future<void> _refresh() async {
    await Future.wait([
      favouritesController.getFavourites(getCategories: true, suppressLoader: true),
      historyController.getHistory(),
      updatesController.getUpdates(),
    ]);
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final pad = compact ? 16.0 : 32.0;
    return Obx(() {
      final category = LibraryData.selectedCategory;
      final items = LibraryData.favouritesIn(
        category,
        query: favouritesController.searchQuery,
        unreadOnly: uiController.libraryUnreadOnly,
      );
      final continueItems = LibraryData.continueReading.take(compact ? 1 : (context.isExpanded ? 3 : 2)).toList();
      final loading = favouritesController.isLoading && favouritesController.favourites.isEmpty;

      return RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(
          slivers: [
            SliverToBoxAdapter(child: compact ? _compactHeader(context) : _wideHeader(context)),
            SliverToBoxAdapter(child: UpdateBanner(margin: EdgeInsets.fromLTRB(pad, 8, pad, 8))),
            if (compact || !context.isExpanded) SliverToBoxAdapter(child: _chips(context, category, pad)),
            if (continueItems.isNotEmpty && favouritesController.searchQuery.isEmpty)
              SliverToBoxAdapter(child: _continueSection(context, continueItems, pad)),
            SliverToBoxAdapter(child: _gridHeader(context, category, items.length, pad)),
            if (loading)
              const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
            else if (items.isEmpty)
              SliverFillRemaining(hasScrollBody: false, child: _empty(context))
            else if (uiController.libraryGrid)
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad, 4, pad, 24),
                sliver: SliverGrid(
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: compact ? 130 : 170,
                    mainAxisSpacing: compact ? 14 : 22,
                    crossAxisSpacing: compact ? 10 : 20,
                    childAspectRatio: compact ? 0.56 : 0.58,
                  ),
                  delegate: SliverChildBuilderDelegate(
                    (context, i) => _NovelTile(fav: items[i]),
                    childCount: items.length,
                  ),
                ),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(pad - 4, 4, pad - 4, 24),
                sliver: SliverList.builder(
                  itemCount: items.length,
                  itemBuilder: (context, i) => _NovelRow(fav: items[i]),
                ),
              ),
          ],
        ),
      );
    });
  }

  Widget _compactHeader(BuildContext context) {
    if (_searching) {
      return Padding(
        padding: const EdgeInsets.fromLTRB(8, 4, 8, 4),
        child: Row(children: [
          IconButton(
            tooltip: 'Close search',
            icon: const Icon(Icons.arrow_back),
            onPressed: () => setState(() {
              _searching = false;
              _search.clear();
              favouritesController.searchQuery = '';
            }),
          ),
          Expanded(
            child: TextField(
              controller: _search,
              autofocus: true,
              decoration: const InputDecoration(hintText: 'Search your library'),
              onChanged: (v) => favouritesController.searchQuery = v,
            ),
          ),
        ]),
      );
    }
    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 4, 4, 0),
      child: Row(children: [
        Expanded(child: Text('Library', style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 22))),
        IconButton(tooltip: 'Search library', icon: const Icon(Icons.search), onPressed: () => setState(() => _searching = true)),
        IconButton(tooltip: 'Sort and filter', icon: const Icon(Icons.tune_rounded), onPressed: () => _sortSheet(context)),
      ]),
    );
  }

  Widget _wideHeader(BuildContext context) {
    final c = context.colors;
    return Container(
      height: 72,
      padding: const EdgeInsets.symmetric(horizontal: 32),
      decoration: BoxDecoration(border: Border(bottom: BorderSide(color: c.outline.withValues(alpha: 0.6)))),
      child: Row(children: [
        ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 560),
          child: SizedBox(
            width: 560,
            child: TextField(
              controller: _search,
              onChanged: (v) => favouritesController.searchQuery = v,
              onSubmitted: (v) {
                if (v.trim().isEmpty) return;
                if (LibraryData.favouritesIn(LibraryData.selectedCategory, query: v).isEmpty) {
                  _searchAllSources(v.trim());
                }
              },
              decoration: const InputDecoration(
                prefixIcon: Icon(Icons.search, size: 20),
                hintText: 'Search your library, or press Enter to search all sources',
              ),
            ),
          ),
        ),
        const Spacer(),
        IconButton.outlined(tooltip: 'Refresh library', icon: const Icon(Icons.refresh_rounded), onPressed: _refresh),
      ]),
    );
  }

  Widget _chips(BuildContext context, String current, double pad) {
    final names = LibraryData.categoryNames;
    return SizedBox(
      height: 50,
      child: ListView(
        scrollDirection: Axis.horizontal,
        padding: EdgeInsets.fromLTRB(pad, 6, pad, 8),
        children: [
          for (final name in names)
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('$name · ${LibraryData.countIn(name)}'),
                selected: name == current,
                labelStyle: TextStyle(
                  color: name == current ? context.colors.surfaceContainer : context.colors.onSurface,
                  fontWeight: name == current ? FontWeight.w600 : FontWeight.w400,
                ),
                onSelected: (_) => uiController.selectedCategory = name,
              ),
            ),
        ],
      ),
    );
  }

  Widget _continueSection(BuildContext context, List<History> items, double pad) {
    final compact = context.isCompact;
    if (compact) {
      return Padding(
        padding: EdgeInsets.fromLTRB(pad, 4, pad, 8),
        child: _ContinueCard(history: items.first, highlighted: true),
      );
    }
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, 16, pad, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Expanded(child: Text('Continue reading', style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: 20))),
          TextButton(
            onPressed: () => uiController.selectedTab = AppDestination.history,
            child: Text('See history', style: TextStyle(color: context.colors.onSurfaceVariant)),
          ),
        ]),
        const SizedBox(height: 10),
        Row(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            for (var i = 0; i < items.length; i++) ...[
              if (i > 0) const SizedBox(width: 16),
              Expanded(child: _ContinueCard(history: items[i])),
            ],
          ],
        ),
      ]),
    );
  }

  Widget _gridHeader(BuildContext context, String category, int count, double pad) {
    final compact = context.isCompact;
    final c = context.colors;
    return Padding(
      padding: EdgeInsets.fromLTRB(pad, compact ? 8 : 22, compact ? 8 : pad, 8),
      child: Row(children: [
        Text(category, style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: compact ? 16 : 20)),
        const SizedBox(width: 10),
        Text('$count novels', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
        const Spacer(),
        if (!compact) ...[
          FilterChip(
            label: const Text('Unread only'),
            selected: uiController.libraryUnreadOnly,
            onSelected: (v) => uiController.libraryUnreadOnly = v,
            selectedColor: c.primaryContainer,
          ),
          const SizedBox(width: 8),
          _SortMenu(),
          const SizedBox(width: 8),
        ],
        SegmentedButton<bool>(
          showSelectedIcon: false,
          style: const ButtonStyle(visualDensity: VisualDensity.compact),
          segments: const [
            ButtonSegment(value: true, icon: Icon(Icons.grid_view_rounded, size: 18), tooltip: 'Grid view'),
            ButtonSegment(value: false, icon: Icon(Icons.view_list_rounded, size: 18), tooltip: 'List view'),
          ],
          selected: {uiController.libraryGrid},
          onSelectionChanged: (s) => uiController.libraryGrid = s.first,
        ),
      ]),
    );
  }

  /// Hands [query] to Browse and clears the library filter so the library isn't left empty on return.
  void _searchAllSources(String query) {
    if (query.isNotEmpty) browseQuery.value = query;
    _search.clear();
    favouritesController.searchQuery = '';
    setState(() => _searching = false);
    uiController.selectedTab = AppDestination.browse;
  }

  Widget _empty(BuildContext context) {
    final searching = favouritesController.searchQuery.isNotEmpty;
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(searching ? Icons.search_off_rounded : Icons.auto_stories_outlined, size: 48, color: context.colors.onSurfaceVariant),
          const SizedBox(height: 12),
          Text(searching ? 'Nothing in this category matches' : 'Nothing here yet',
              style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
          const SizedBox(height: 6),
          Text(
            searching ? 'Press Enter to search all sources instead.' : 'Find a novel in Browse and add it to your library.',
            textAlign: TextAlign.center,
            style: TextStyle(color: context.colors.onSurfaceVariant),
          ),
          const SizedBox(height: 16),
          FilledButton.tonal(
            onPressed: () => _searchAllSources(favouritesController.searchQuery),
            child: const Text('Go to Browse'),
          ),
        ]),
      ),
    );
  }

  void _sortSheet(BuildContext context) {
    showModalBottomSheet(
      context: context,
      builder: (context) => Obx(() => SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
              child: Column(mainAxisSize: MainAxisSize.min, children: [
                SwitchListTile(
                  title: const Text('Unread only'),
                  value: uiController.libraryUnreadOnly,
                  onChanged: (v) => uiController.libraryUnreadOnly = v,
                ),
                const Divider(),
                for (final s in SortBy.values)
                  ListTile(
                    title: Text(_sortLabel(s)),
                    trailing: favouritesController.sortOrder == s
                        ? Icon(favouritesController.sortAsc ? Icons.arrow_upward : Icons.arrow_downward,
                            color: context.colors.primary)
                        : null,
                    onTap: () {
                      if (favouritesController.sortOrder == s) {
                        favouritesController.sortAsc = !favouritesController.sortAsc;
                      } else {
                        favouritesController.sortOrder = s;
                      }
                    },
                  ),
              ]),
            ),
          )),
    );
  }
}

String _sortLabel(SortBy s) {
  switch (s) {
    case SortBy.dateAdded:
      return 'Date added';
    case SortBy.lastRead:
      return 'Last read';
    case SortBy.lastUpdated:
      return 'Last updated';
    case SortBy.title:
      return 'Title';
    case SortBy.author:
      return 'Author';
  }
}

class _SortMenu extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final asc = favouritesController.sortAsc;
      final order = favouritesController.sortOrder;
      return MenuAnchor(
          builder: (context, controller, _) => OutlinedButton.icon(
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
            icon: Icon(asc ? Icons.arrow_upward : Icons.arrow_downward, size: 16),
            label: Text('Sort: ${_sortLabel(order)}'),
          ),
          menuChildren: [
            for (final s in SortBy.values)
              MenuItemButton(
                leadingIcon: Icon(order == s ? Icons.check : null, size: 18),
                onPressed: () {
                  if (favouritesController.sortOrder == s) {
                    favouritesController.sortAsc = !favouritesController.sortAsc;
                  } else {
                    favouritesController.sortOrder = s;
                  }
                },
                child: Text(_sortLabel(s)),
              ),
          ],
        );
    });
  }
}

/// Resume card built from the latest history entry for a novel.
class _ContinueCard extends StatelessWidget {
  const _ContinueCard({required this.history, this.highlighted = false});
  final History history;
  final bool highlighted;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final novel = history.novel!;
    final fav = LibraryData.favourite(history.chapter.novelUrl, history.source);
    final total = fav?.chapterCount ?? 0;
    final unread = fav == null ? 0 : LibraryData.unreadCount(fav);
    final sub = unread > 0 ? '$unread new · ${relativeTime(history.lastRead)}' : relativeTime(history.lastRead);
    return Material(
      color: highlighted ? c.primaryContainer.withValues(alpha: 0.5) : c.surface,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(color: highlighted ? c.primary.withValues(alpha: 0.3) : c.outline),
      ),
      child: InkWell(
        borderRadius: BorderRadius.circular(16),
        onTap: () => resumeFromHistory(context, history),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
            CoverImage(cover: novel.cover, title: novel.title, width: 64, height: 96, radius: 8, showTitle: false),
            const SizedBox(width: 14),
            Expanded(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (highlighted)
                  Text('CONTINUE READING',
                      style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600, letterSpacing: 0.8, color: c.primary)),
                Text(novel.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                const SizedBox(height: 4),
                Text(
                  'Ch ${history.chapter.index}${history.chapter.title.isNotEmpty ? ' · ${history.chapter.title}' : ''}',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 8),
                ThinProgress(value: total > 0 ? history.chapter.index / total : history.position),
                const SizedBox(height: 8),
                Row(children: [
                  Expanded(child: Text(sub, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant))),
                  if (!highlighted)
                    FilledButton(
                      style: FilledButton.styleFrom(minimumSize: const Size(0, 32), padding: const EdgeInsets.symmetric(horizontal: 14)),
                      onPressed: () => resumeFromHistory(context, history),
                      child: const Text('Resume'),
                    ),
                ]),
              ]),
            ),
          ]),
        ),
      ),
    );
  }
}

class _NovelTile extends StatelessWidget {
  const _NovelTile({required this.fav});
  final FavouriteWithNovelMeta fav;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => openNovel(context, url: fav.url, source: fav.source, categories: fav.categories),
      onLongPress: () => novelActionsSheet(context, fav),
      onSecondaryTap: () => novelActionsSheet(context, fav),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Expanded(
          child: CoverImage(
            cover: fav.cover,
            title: fav.title,
            progress: LibraryData.progress(fav),
            topLeft: _readBadge(context, fav),
          ),
        ),
        const SizedBox(height: 6),
        Text(fav.title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
        Text(_progressLabel(fav), maxLines: 1, style: TextStyle(fontSize: 12, color: context.colors.onSurfaceVariant)),
      ]),
    );
  }
}

class _NovelRow extends StatelessWidget {
  const _NovelRow({required this.fav});
  final FavouriteWithNovelMeta fav;

  @override
  Widget build(BuildContext context) {
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 4, vertical: 4),
      leading: CoverImage(cover: fav.cover, title: fav.title, width: 44, height: 64, radius: 6, showTitle: false),
      title: Text(fav.title, maxLines: 1, overflow: TextOverflow.ellipsis),
      subtitle: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(_progressLabel(fav) + (fav.lastRead != null ? ' · ${relativeTime(fav.lastRead)}' : '')),
        const SizedBox(height: 6),
        ThinProgress(value: LibraryData.progress(fav), height: 3),
      ]),
      trailing: _readBadge(context, fav),
      onTap: () => openNovel(context, url: fav.url, source: fav.source, categories: fav.categories),
      onLongPress: () => novelActionsSheet(context, fav),
    );
  }
}

/// Read / chapter count badge, same rules as the old library card: the green
/// read count shows once something is read, and the chapter count shows until
/// everything is read.
Widget? _readBadge(BuildContext context, FavouriteWithNovelMeta f) {
  final showRead = f.readCount > 0;
  final showTotal = f.chapterCount > 0 && f.readCount < f.chapterCount;
  if (!showRead && !showTotal) return null;
  const style = TextStyle(fontSize: 11, color: Colors.white, fontWeight: FontWeight.w600);
  return SegmentedBadgeRow(items: [
    if (showRead)
      BadgeData(
        label: '${f.readCount}',
        toolTip: 'Read',
        backgroundColor: Theme.of(context).brightness == Brightness.dark
            ? const Color(0xFF4CAF50).withValues(alpha: 0.9)
            : const Color(0xFF66BB6A),
        textStyle: style,
      ),
    if (showTotal)
      BadgeData(
        label: '${f.chapterCount}',
        toolTip: 'Chapters',
        backgroundColor: context.colors.primary.withValues(alpha: 0.9),
        textStyle: style.copyWith(fontWeight: FontWeight.w500),
      ),
  ]);
}

String _progressLabel(FavouriteWithNovelMeta f) {
  if (f.readCount == 0) return 'Not started · ${f.chapterCount} ch';
  if (f.readCount >= f.chapterCount) return 'Finished · ${f.chapterCount} ch';
  return 'Ch ${f.readCount} of ${f.chapterCount}';
}

/// Opens the reader at the chapter recorded in [history].
Future<void> resumeFromHistory(BuildContext context, History history) => resumeFromHistoryEntry(context, history);

/// Long-press actions for a library entry: move between categories or remove.
Future<void> novelActionsSheet(BuildContext context, FavouriteWithNovelMeta fav) async {
  final selected = <String>{...fav.categories};
  await showModalBottomSheet(
    context: context,
    builder: (context) => StatefulBuilder(
      builder: (context, setState) => SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 16),
          child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(fav.title, style: context.text.titleMedium?.copyWith(fontWeight: FontWeight.w600)),
            const SizedBox(height: 14),
            const Text('Categories', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
            const SizedBox(height: 8),
            Wrap(spacing: 8, runSpacing: 8, children: [
              for (final name in LibraryData.categoryNames)
                FilterChip(
                  label: Text(name),
                  selected: selected.contains(name),
                  selectedColor: context.colors.primaryContainer,
                  onSelected: (v) => setState(() => v ? selected.add(name) : selected.remove(name)),
                ),
            ]),
            const SizedBox(height: 16),
            Row(children: [
              TextButton.icon(
                onPressed: () async {
                  Navigator.pop(context);
                  await client.removeFromFavourites(fav.url, fav.source);
                  await favouritesController.getFavourites(suppressLoader: true);
                },
                icon: Icon(Icons.delete_outline, color: context.colors.error),
                label: Text('Remove from library', style: TextStyle(color: context.colors.error)),
              ),
              const Spacer(),
              FilledButton(
                onPressed: () async {
                  Navigator.pop(context);
                  final cats = selected.isEmpty ? [LibraryData.defaultCategory] : selected.toList();
                  await client.updateFavouriteCategory(fav.url, fav.source, cats);
                  await favouritesController.getFavourites(suppressLoader: true);
                },
                child: const Text('Save'),
              ),
            ]),
          ]),
        ),
      ),
    ),
  );
}

/// Query handed from the Library search box to Browse.
final browseQuery = ''.obs;
