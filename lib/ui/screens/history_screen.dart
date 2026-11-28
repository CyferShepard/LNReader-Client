import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/updates_screen.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

/// Reading history: the latest chapter you opened for each novel, grouped by day.
class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key, this.showBack = false});

  /// True when pushed from More on phones.
  final bool showBack;

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  final _search = TextEditingController();
  bool _searching = false;

  Future<void> _remove(History h) async {
    await historyController.removeFromHistory(h.url, h.source);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(
      content: Text('Removed “${h.novel?.title ?? h.chapter.title}” from history'),
      action: SnackBarAction(
        label: 'Undo',
        onPressed: () async {
          await client.addToHistory(
            chapter: ChapterListItem(
              source: h.chapter.source,
              url: h.chapter.url,
              index: h.chapter.index,
              title: h.chapter.title,
              date: h.chapter.dateAdded.toIso8601String(),
              novelUrl: h.chapter.novelUrl,
            ),
            source: h.source,
            page: h.page,
            position: h.position,
          );
          historyController.getHistory();
        },
      ),
    ));
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final pad = compact ? 0.0 : 32.0;
    final body = Obx(() {
      final q = historyController.searchQuery.toLowerCase();
      final items = historyController.history.where((h) {
        if (q.isEmpty) return true;
        return (h.novel?.title.toLowerCase().contains(q) ?? false) || h.chapter.title.toLowerCase().contains(q);
      }).toList();
      final groups = <String, List<History>>{};
      for (final h in items) {
        groups.putIfAbsent(dayLabel(h.lastRead), () => []).add(h);
      }
      return RefreshIndicator(
        onRefresh: historyController.getHistory,
        child: CustomScrollView(slivers: [
          if (!compact)
            SliverToBoxAdapter(
              child: PageHeader(
                title: 'History',
                subtitle: 'The last chapter you opened in each novel, newest first.',
                actions: [
                  SizedBox(
                    width: 300,
                    child: TextField(
                      controller: _search,
                      onChanged: (v) => historyController.searchQuery = v,
                      decoration: const InputDecoration(prefixIcon: Icon(Icons.search, size: 18), hintText: 'Search history'),
                    ),
                  ),
                ],
              ),
            ),
          if (historyController.isLoading && items.isEmpty)
            const SliverFillRemaining(hasScrollBody: false, child: Center(child: CircularProgressIndicator()))
          else if (items.isEmpty)
            SliverFillRemaining(
              hasScrollBody: false,
              child: Center(
                child: Column(mainAxisSize: MainAxisSize.min, children: [
                  Icon(Icons.schedule_rounded, size: 48, color: context.colors.onSurfaceVariant),
                  const SizedBox(height: 12),
                  Text(q.isEmpty ? 'No history yet' : 'Nothing matches', style: const TextStyle(fontWeight: FontWeight.w600)),
                ]),
              ),
            )
          else
            SliverPadding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 24),
              sliver: SliverList.list(children: [
                for (final e in groups.entries) ...[
                  SectionLabel(e.key, padding: EdgeInsets.fromLTRB(compact ? 16 : 0, 16, 0, 6)),
                  for (final h in e.value) _HistoryRow(history: h, onRemove: () => _remove(h)),
                ],
                if (compact)
                  Padding(
                    padding: const EdgeInsets.all(16),
                    child: Text('Swipe a row left to remove it from history.',
                        style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
                  ),
              ]),
            ),
        ]),
      );
    });

    if (!compact) return body;
    return Scaffold(
      appBar: AppBar(
        automaticallyImplyLeading: widget.showBack,
        title: _searching
            ? TextField(
                controller: _search,
                autofocus: true,
                decoration: const InputDecoration(hintText: 'Search history', filled: false, border: InputBorder.none),
                onChanged: (v) => historyController.searchQuery = v,
              )
            : const Text('History'),
        actions: [
          IconButton(
            tooltip: _searching ? 'Close search' : 'Search history',
            icon: Icon(_searching ? Icons.close : Icons.search),
            onPressed: () => setState(() {
              _searching = !_searching;
              if (!_searching) {
                _search.clear();
                historyController.searchQuery = '';
              }
            }),
          ),
        ],
      ),
      body: body,
    );
  }
}

class _HistoryRow extends StatelessWidget {
  const _HistoryRow({required this.history, required this.onRemove});
  final History history;
  final VoidCallback onRemove;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final compact = context.isCompact;
    final h = history;
    final fav = LibraryData.favourite(h.chapter.novelUrl, h.source);
    final title = h.novel?.title ?? fav?.title ?? h.chapter.novelUrl;
    final pct = (h.position * 100).round().clamp(0, 100);
    final row = InkWell(
      borderRadius: BorderRadius.circular(12),
      onTap: () => resumeFromHistoryEntry(context, h),
      child: Container(
        margin: EdgeInsets.only(bottom: compact ? 0 : 6),
        padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 12, vertical: compact ? 8 : 10),
        decoration: compact ? null : BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12)),
        child: Row(children: [
          if (!compact)
            SizedBox(width: 56, child: Text(hhmm(h.lastRead), style: TextStyle(fontSize: 13, color: c.onSurfaceVariant))),
          CoverImage(cover: h.novel?.cover ?? fav?.cover, title: title, width: compact ? 40 : 36, height: compact ? 60 : 54, radius: 6, showTitle: false),
          const SizedBox(width: 14),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(title, maxLines: 1, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
              const SizedBox(height: 2),
              Text(
                'Ch ${h.chapter.index} · ${h.chapter.title}${compact ? ' · ${pct >= 99 ? 'done' : '$pct%'}' : ''}',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
              ),
              if (compact) ...[const SizedBox(height: 6), ThinProgress(value: h.position, height: 3)],
            ]),
          ),
          if (compact)
            Padding(
              padding: const EdgeInsets.only(left: 8),
              child: Text(hhmm(h.lastRead), style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
            )
          else ...[
            SizedBox(
              width: 120,
              child: Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
                Text(pct >= 99 ? 'Finished' : '$pct% read', style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
                const SizedBox(height: 4),
                ThinProgress(value: h.position),
              ]),
            ),
            const SizedBox(width: 16),
            FilledButton.tonal(
              style: FilledButton.styleFrom(minimumSize: const Size(0, 34)),
              onPressed: () => resumeFromHistoryEntry(context, h),
              child: const Text('Resume'),
            ),
            IconButton(tooltip: 'Remove from history', icon: const Icon(Icons.close, size: 18), onPressed: onRemove),
          ],
        ]),
      ),
    );
    if (!compact) return row;
    return Dismissible(
      key: ValueKey('${h.source}|${h.url}'),
      direction: DismissDirection.endToStart,
      background: Container(
        color: c.errorContainer,
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 24),
        child: Icon(Icons.delete_outline, color: c.onErrorContainer),
      ),
      onDismissed: (_) => onRemove(),
      child: row,
    );
  }
}
