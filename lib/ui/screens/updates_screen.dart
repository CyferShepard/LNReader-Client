import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/models/favouritesWithChapterMeta.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/ui/widgets/download_button.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/reader_screen.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

class _NovelGroup {
  final String key;
  final FavouriteWitChapterMeta first;
  final List<FavouriteWitChapterMeta> chapters = [];
  _NovelGroup(this.key, this.first);
  int get unread => chapters.where(LibraryData.isUpdateUnread).length;
}

class _DayGroup {
  final String label;
  final List<_NovelGroup> novels = [];
  _DayGroup(this.label);
}

List<_DayGroup> _group(List<FavouriteWitChapterMeta> updates, String query) {
  final q = query.toLowerCase();
  final days = <_DayGroup>[];
  for (final u in updates) {
    if (q.isNotEmpty && !u.title.toLowerCase().contains(q) && !u.chapter.title.toLowerCase().contains(q)) continue;
    final label = dayLabel(u.chapter.dateAdded);
    var day = days.isNotEmpty && days.last.label == label ? days.last : null;
    if (day == null) {
      day = _DayGroup(label);
      days.add(day);
    }
    final key = '${u.chapter.source}|${u.chapter.novelUrl}';
    var novel = day.novels.firstWhereOrNull((n) => n.key == key);
    if (novel == null) {
      novel = _NovelGroup(key, u);
      day.novels.add(novel);
    }
    novel.chapters.add(u);
  }
  return days;
}

class UpdatesScreen extends StatelessWidget {
  const UpdatesScreen({super.key});

  Future<void> _refresh() async {
    await Future.wait([updatesController.getUpdates(), historyController.getHistory()]);
  }

  Future<void> _markAllRead(BuildContext context) async {
    final unread = updatesController.updates.where(LibraryData.isUpdateUnread).toList();
    if (unread.isEmpty) return;
    final bySource = <String, List<ChapterListItem>>{};
    final newestPerNovel = <String, FavouriteWitChapterMeta>{};
    for (final u in unread) {
      bySource.putIfAbsent(u.chapter.source, () => []).add(_asListItem(u));
      final key = '${u.chapter.source}|${u.chapter.novelUrl}';
      final cur = newestPerNovel[key];
      if (cur == null || u.chapter.index > cur.chapter.index) newestPerNovel[key] = u;
    }
    for (final e in bySource.entries) {
      await client.markAsRead(chapters: e.value, source: e.key, position: 1);
    }
    // Record the newest chapter last so it becomes the resume point.
    for (final u in newestPerNovel.values) {
      await client.addToHistory(chapter: _asListItem(u), source: u.chapter.source, page: 0, position: 1);
    }
    await Future.wait([historyController.getHistory(), favouritesController.getFavourites(suppressLoader: true)]);
    if (context.mounted) {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('Marked ${unread.length} chapters as read')));
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final pad = compact ? 12.0 : 32.0;
    return Obx(() {
      final updates = updatesController.updates;
      final days = _group(updates, updatesController.searchQuery);
      final unread = LibraryData.unreadUpdates;
      final novels = updates.where(LibraryData.isUpdateUnread).map((u) => u.chapter.novelUrl).toSet().length;
      return RefreshIndicator(
        onRefresh: _refresh,
        child: CustomScrollView(slivers: [
          SliverToBoxAdapter(
            child: PageHeader(
              title: 'Updates',
              subtitle: unread == 0 ? 'You’re all caught up' : '$unread new chapters across $novels novels',
              actions: [
                if (!compact)
                  Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: OutlinedButton.icon(onPressed: _refresh, icon: const Icon(Icons.refresh, size: 18), label: const Text('Refresh')),
                  ),
                if (unread > 0)
                  compact
                      ? TextButton(onPressed: () => _markAllRead(context), child: const Text('Mark all read'))
                      : OutlinedButton(onPressed: () => _markAllRead(context), child: const Text('Mark all read')),
              ],
            ),
          ),
          if (updatesController.isLoading && updates.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
          else if (days.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.notifications_none_rounded, size: 48, color: context.colors.onSurfaceVariant),
                  const SizedBox(height: 12),
                  const Text('No new chapters yet', style: TextStyle(fontWeight: FontWeight.w600)),
                  const SizedBox(height: 6),
                  Text('New chapters for novels in your library show up here.',
                      style: TextStyle(color: context.colors.onSurfaceVariant)),
                ]),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
              sliver: SliverList.builder(
                itemCount: days.length + 1,
                itemBuilder: (context, i) {
                  if (i == days.length) {
                    if (updatesController.currentPage >= updatesController.totalPages) return const SizedBox(height: 16);
                    return Center(
                      child: TextButton(onPressed: updatesController.loadMoreUpdates, child: const Text('Load older updates')),
                    );
                  }
                  final day = days[i];
                  return ConstrainedBox(
                    constraints: const BoxConstraints(maxWidth: 980),
                    child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      SectionLabel(day.label, padding: EdgeInsets.fromLTRB(compact ? 4 : 0, 16, 0, 8)),
                      for (final n in day.novels) _NovelUpdateCard(group: n),
                    ]),
                  );
                },
              ),
            ),
        ]),
      );
    });
  }
}

ChapterListItem _asListItem(FavouriteWitChapterMeta u) => ChapterListItem(
      source: u.chapter.source,
      url: u.chapter.url,
      index: u.chapter.index,
      title: u.chapter.title,
      date: u.chapter.dateAdded.toIso8601String(),
      novelUrl: u.chapter.novelUrl,
    );

class _NovelUpdateCard extends StatefulWidget {
  const _NovelUpdateCard({required this.group});
  final _NovelGroup group;

  @override
  State<_NovelUpdateCard> createState() => _NovelUpdateCardState();
}

class _NovelUpdateCardState extends State<_NovelUpdateCard> {
  bool _expanded = false;

  Future<void> _openChapter(FavouriteWitChapterMeta u) async {
    final fav = LibraryData.favourite(u.chapter.novelUrl, u.chapter.source);
    apiController.clearDetails();
    apiController.currentSource = u.chapter.source;
    // Not awaited: the reader opens at once and shows a spinner while this loads.
    apiController.fetchDetails(
      u.chapter.novelUrl,
      source: u.chapter.source,
      canCacheChapters: true,
      canCacheNovel: true,
      categories: fav?.categories,
      additionalProps: u.additionalProps,
      startChapterUrl: u.chapter.url,
    );
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(source: u.chapter.source)));
    historyController.getHistory();
  }

  @override
  Widget build(BuildContext context) {
    final g = widget.group;
    final c = context.colors;
    final compact = context.isCompact;
    final shown = _expanded ? g.chapters : g.chapters.take(3).toList();
    final hidden = g.chapters.length - shown.length;
    final h = LibraryData.historyFor(g.first.chapter.novelUrl, g.first.chapter.source);
    final unread = g.unread;
    return Container(
      margin: const EdgeInsets.only(bottom: 10),
      padding: EdgeInsets.all(compact ? 12 : 16),
      decoration: BoxDecoration(
        color: c.surface,
        borderRadius: BorderRadius.circular(14),
        border: Border.all(color: c.outline),
      ),
      child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        InkWell(
          onTap: () => openNovel(context, url: g.first.chapter.novelUrl, source: g.first.chapter.source),
          child: CoverImage(cover: g.first.cover, title: g.first.title, width: compact ? 40 : 56, height: compact ? 60 : 84, radius: 6, showTitle: false),
        ),
        SizedBox(width: compact ? 12 : 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Row(children: [
              Expanded(
                child: Row(children: [
                  Flexible(
                    child: InkWell(
                      onTap: () => openNovel(context, url: g.first.chapter.novelUrl, source: g.first.chapter.source),
                      child: Text(g.first.title,
                          maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
                    ),
                  ),
                  const SizedBox(width: 8),
                  if (unread > 0) CountBadge(unread, label: '$unread new'),
                ]),
              ),
              if (!compact) ...[
                if (h != null)
                  FilledButton.tonal(
                    style: FilledButton.styleFrom(minimumSize: const Size(0, 32)),
                    onPressed: () => resumeFromHistoryEntry(context, h),
                    child: Text('Continue Ch ${h.chapter.index}'),
                  ),
              ],
            ]),
            if (compact && h != null)
              Padding(
                padding: const EdgeInsets.only(top: 2),
                child: Text('You’re on Ch ${h.chapter.index}', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
              ),
            const SizedBox(height: 6),
            for (final u in shown) _chapterRow(context, u),
            if (hidden > 0)
              TextButton(
                style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
                onPressed: () => setState(() => _expanded = true),
                child: Text('Show $hidden more chapters'),
              ),
          ]),
        ),
      ]),
    );
  }

  Widget _chapterRow(BuildContext context, FavouriteWitChapterMeta u) {
    final c = context.colors;
    final unread = LibraryData.isUpdateUnread(u);
    return InkWell(
      borderRadius: BorderRadius.circular(8),
      onTap: () => _openChapter(u),
      child: SizedBox(
        height: 36,
        child: Row(children: [
          SizedBox(
            width: 48,
            child: Text('${u.chapter.index}',
                style: TextStyle(fontSize: 13, color: c.onSurfaceVariant, fontFeatures: const [FontFeature.tabularFigures()])),
          ),
          Expanded(
            child: Text(u.chapter.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, color: unread ? c.onSurface : c.onSurfaceVariant)),
          ),
          if (!context.isCompact)
            Text(hhmm(u.chapter.dateAdded), style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
          if (offlineSupported) DownloadChapterButton(chapter: _asListItem(u)),
        ]),
      ),
    );
  }
}

/// Resume helper shared with History.
Future<void> resumeFromHistoryEntry(BuildContext context, History history) async {
  final fav = LibraryData.favourite(history.chapter.novelUrl, history.source);
  apiController.clearDetails();
  apiController.currentSource = history.source;
  // Not awaited: the reader opens at once and shows a spinner while this loads.
  apiController.fetchDetails(
    history.chapter.novelUrl,
    source: history.source,
    canCacheChapters: true,
    canCacheNovel: true,
    categories: fav?.categories,
    additionalProps: history.novel?.additionalProps,
    startChapterUrl: history.url,
  );
  await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(source: history.source)));
  historyController.getHistory();
  favouritesController.getFavourites(suppressLoader: true);
}
