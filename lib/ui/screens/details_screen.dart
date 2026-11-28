import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/models/details.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/services/offline_store.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/reader_screen.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';
import 'package:light_novel_reader_client/ui/widgets/download_button.dart';

/// Novel details: a clear continue action, library controls, and a chapter
/// list with search, filters and bulk actions. Two panes on wide screens.
class DetailsScreen extends StatefulWidget {
  const DetailsScreen({super.key, required this.source});
  final String source;

  @override
  State<DetailsScreen> createState() => _DetailsScreenState();
}

class _DetailsScreenState extends State<DetailsScreen> {
  final _find = TextEditingController();
  String _query = '';
  bool _unreadOnly = false;
  bool _summaryOpen = false;
  int? _rangeAnchor;
  bool _rangeMode = false;

  @override
  void dispose() {
    uiController.clearChapterSelection();
    _find.dispose();
    super.dispose();
  }

  History? _historyFor(ChapterListItem c) =>
      historyController.novelhistory.firstWhereOrNull((h) => h.chapter.url == c.url && h.source == widget.source);

  int get _lastReadIndex {
    final h = historyController.getLatestChapterHistory();
    return h?.chapter.index ?? 0;
  }

  List<ChapterListItem> _visibleChapters() {
    final all = apiController.chapters ?? [];
    final q = _query.trim().toLowerCase();
    final isNum = int.tryParse(q) != null;
    return all.where((c) {
      if (_unreadOnly && _historyFor(c) != null) return false;
      if (q.isEmpty) return true;
      if (isNum) return c.index.toString().startsWith(q);
      return c.title.toLowerCase().contains(q);
    }).toList();
  }

  Future<void> _openChapter(ChapterListItem c) async {
    apiController.fetchChapter(c.url, source: widget.source, additionalProps: c.additionalProps);
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(source: widget.source)));
  }

  Future<void> _continue() async {
    final last = apiController.details?.lastHistory;
    final chapters = apiController.chapters ?? [];
    if (last == null) {
      if (chapters.isEmpty) return;
      final first = chapters.reduce((a, b) => a.index <= b.index ? a : b);
      return _openChapter(first);
    }
    final c = chapters.firstWhereOrNull((c) => c.url == last.url);
    if (apiController.chapter?.url != last.url) {
      apiController.fetchChapter(last.url, source: widget.source, additionalProps: c?.additionalProps);
    }
    await Navigator.of(context).push(MaterialPageRoute(builder: (_) => ReaderScreen(source: widget.source)));
  }

  void _toggleSelect(ChapterListItem c) {
    if (_rangeMode && _rangeAnchor != null) {
      final lo = _rangeAnchor! < c.index ? _rangeAnchor! : c.index;
      final hi = _rangeAnchor! < c.index ? c.index : _rangeAnchor!;
      for (final ch in apiController.chapters ?? <ChapterListItem>[]) {
        if (ch.index >= lo && ch.index <= hi) uiController.selectedChapters.add(ch.index);
      }
      uiController.toggleChapterSelection(c.index);
      uiController.toggleChapterSelection(c.index); // keeps multiSelectMode in sync
      setState(() {
        _rangeMode = false;
        _rangeAnchor = null;
      });
      return;
    }
    if (_rangeMode) {
      _rangeAnchor = c.index;
    }
    uiController.toggleChapterSelection(c.index);
  }

  List<ChapterListItem> get _selected =>
      (apiController.chapters ?? []).where((c) => uiController.selectedChapters.contains(c.index)).toList();

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final d = apiController.details;
      final expanded = context.isExpanded;
      if (d == null) {
        return Scaffold(
          appBar: AppBar(),
          body: Center(
            child: apiController.isLoading
                ? const CircularProgressIndicator()
                : Text('Couldn’t load this novel.', style: TextStyle(color: context.colors.onSurfaceVariant)),
          ),
        );
      }
      final selecting = uiController.multiSelectMode;
      return Scaffold(
        appBar: AppBar(
          title: expanded ? null : const SizedBox.shrink(),
          actions: [
            IconButton(
              tooltip: 'Refresh details',
              icon: const Icon(Icons.refresh_rounded),
              onPressed: () => apiController.fetchDetails(
                d.url!,
                source: widget.source,
                refresh: true,
                canCacheChapters: favouritesController.isFavourite(d.url!, widget.source),
                canCacheNovel: favouritesController.isFavourite(d.url!, widget.source),
                additionalProps: d.additionalProps,
              ),
            ),
            if (d.fullUrl != null)
              IconButton(tooltip: 'Open in browser', icon: const Icon(Icons.open_in_new_rounded), onPressed: () => openExternal(d.fullUrl)),
            const SizedBox(width: 8),
          ],
        ),
        bottomNavigationBar: selecting ? _selectionBar(context) : null,
        body: expanded
            ? Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
                SizedBox(
                  width: 460,
                  child: ListView(padding: const EdgeInsets.fromLTRB(36, 8, 36, 28), children: _info(context, d)),
                ),
                VerticalDivider(width: 1, color: context.colors.outline),
                Expanded(child: _chapterPane(context, d)),
              ])
            : CustomScrollView(slivers: [
                SliverPadding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
                  sliver: SliverList.list(children: _info(context, d)),
                ),
                SliverToBoxAdapter(child: _chapterHeader(context, d)),
                ..._chapterSlivers(context),
              ]),
      );
    });
  }

  List<Widget> _info(BuildContext context, Details d) {
    final c = context.colors;
    final expanded = context.isExpanded;
    final inLibrary = favouritesController.isFavourite(d.url ?? '', widget.source);
    final last = d.lastHistory;
    final total = apiController.chapters?.length ?? int.tryParse(d.chapters) ?? 0;
    return [
      Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
        CoverImage(cover: d.cover, title: d.title, width: expanded ? 150 : 110, height: expanded ? 225 : 165, radius: 12),
        const SizedBox(width: 18),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(d.title,
                style: GoogleFonts.literata(fontSize: expanded ? 26 : 21, fontWeight: FontWeight.w600, height: 1.2, color: c.onSurface)),
            const SizedBox(height: 8),
            if (d.author.isNotEmpty) Text(d.author, style: TextStyle(fontSize: 14, color: c.onSurfaceVariant)),
            const SizedBox(height: 10),
            Wrap(spacing: 6, runSpacing: 6, children: [
              if (d.status.isNotEmpty) _pill(context, d.status, highlight: true),
              _pill(context, widget.source),
              if (total > 0) _pill(context, '$total ch'),
            ]),
            if (d.lastUpdate.isNotEmpty && d.lastUpdate != 'Unknown') ...[
              const SizedBox(height: 8),
              Text('Updated ${d.lastUpdate}', style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
            ],
          ]),
        ),
      ]),
      const SizedBox(height: 20),
      SizedBox(
        height: 50,
        child: FilledButton.icon(
          onPressed: apiController.isChaptersLoading ? null : _continue,
          icon: const Icon(Icons.play_arrow_rounded),
          label: Text(last == null
              ? 'Start reading'
              : 'Continue · Ch ${last.chapter.index}${last.position > 0 && last.position < 1 ? ', ${(last.position * 100).round()}%' : ''}'),
        ),
      ),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
          child: OutlinedButton.icon(
            onPressed: () => favouritesController.addToFavourites(d.url!, widget.source),
            icon: Icon(inLibrary ? Icons.favorite : Icons.favorite_border, color: inLibrary ? c.primary : null, size: 18),
            label: Text(inLibrary ? 'In library' : 'Add to library'),
          ),
        ),
        if (inLibrary) ...[
          const SizedBox(width: 8),
          Expanded(child: _categoryMenu(context, d)),
        ],
        if (offlineSupported && inLibrary) ...[
          const SizedBox(width: 8),
          _downloadMenu(context),
        ],
      ]),
      if (d.summary.isNotEmpty) ...[
        const SizedBox(height: 20),
        Text('Summary', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: c.onSurfaceVariant)),
        const SizedBox(height: 6),
        Text(d.summary,
            maxLines: _summaryOpen ? null : 4,
            overflow: _summaryOpen ? null : TextOverflow.ellipsis,
            style: const TextStyle(fontSize: 14, height: 1.55)),
        TextButton(
          style: TextButton.styleFrom(padding: EdgeInsets.zero, minimumSize: const Size(0, 32)),
          onPressed: () => setState(() => _summaryOpen = !_summaryOpen),
          child: Text(_summaryOpen ? 'Show less' : 'Show more'),
        ),
      ],
      if (d.genre.isNotEmpty) ...[
        const SizedBox(height: 8),
        Wrap(spacing: 6, runSpacing: 6, children: [
          for (final g in d.genre)
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
              decoration: BoxDecoration(borderRadius: BorderRadius.circular(8), border: Border.all(color: c.outline)),
              child: Text(g, style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
            ),
        ]),
      ],
    ];
  }

  Widget _pill(BuildContext context, String label, {bool highlight = false}) {
    final c = context.colors;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 9, vertical: 4),
      decoration: BoxDecoration(
        color: highlight ? c.primaryContainer : c.surfaceContainerHighest,
        borderRadius: BorderRadius.circular(99),
      ),
      child: Text(label, style: TextStyle(fontSize: 12, color: highlight ? c.primary : c.onSurfaceVariant)),
    );
  }

  Widget _categoryMenu(BuildContext context, Details d) {
    final current = d.categories.isEmpty ? [LibraryData.defaultCategory] : d.categories;
    return MenuAnchor(
      builder: (context, controller, _) => OutlinedButton(
        onPressed: () => controller.isOpen ? controller.close() : controller.open(),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Flexible(child: Text(current.join(', '), overflow: TextOverflow.ellipsis)),
          const Icon(Icons.arrow_drop_down),
        ]),
      ),
      menuChildren: [
        for (final name in LibraryData.categoryNames)
          CheckboxMenuButton(
            value: current.contains(name),
            closeOnActivate: false,
            onChanged: (v) {
              final next = {...current};
              v == true ? next.add(name) : next.remove(name);
              if (next.isEmpty) next.add(LibraryData.defaultCategory);
              apiController.currentSource = widget.source;
              apiController.setCategories(next.toList(), novelDetails: d);
            },
            child: Text(name),
          ),
      ],
    );
  }

  Widget _downloadMenu(BuildContext context) {
    final store = OfflineStore.instance;
    final chapters = [...(apiController.chapters ?? <ChapterListItem>[])]..sort((a, b) => a.index.compareTo(b.index));
    final unread = chapters.where((c) => _historyFor(c) == null).toList();
    final next10 = chapters.where((c) => c.index > _lastReadIndex).take(10).toList();
    return Obx(() {
      final busy = store.queued > 0;
      return MenuAnchor(
          builder: (context, controller, _) => IconButton.outlined(
            tooltip: 'Download for offline',
            icon: busy
                ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2))
                : const Icon(Icons.download_rounded, size: 20),
            onPressed: () => controller.isOpen ? controller.close() : controller.open(),
          ),
          menuChildren: [
            MenuItemButton(onPressed: () => _download(next10), child: Text('Next ${next10.length} chapters')),
            MenuItemButton(onPressed: () => _download(unread), child: Text('All unread (${unread.length})')),
            MenuItemButton(
              onPressed: () => store.removeAllFor(widget.source, chapters.map((c) => c.url)),
              child: const Text('Delete downloads for this novel'),
            ),
          ],
        );
    });
  }

  Future<void> _download(List<ChapterListItem> list) async {
    if (list.isEmpty) return;
    final messenger = ScaffoldMessenger.of(context);
    messenger.showSnackBar(SnackBar(content: Text('Downloading ${list.length} chapters…')));
    final ok = await OfflineStore.instance.downloadMany(list);
    messenger.showSnackBar(SnackBar(content: Text('$ok of ${list.length} chapters saved for offline reading')));
  }

  Widget _chapterPane(BuildContext context, Details d) {
    return CustomScrollView(slivers: [
      SliverToBoxAdapter(child: _chapterHeader(context, d)),
      ..._chapterSlivers(context),
    ]);
  }

  Widget _chapterHeader(BuildContext context, Details d) {
    final c = context.colors;
    final expanded = context.isExpanded;
    final chapters = apiController.chapters ?? [];
    final read = historyController.novelhistory.length.clamp(0, chapters.length);
    final newCount = chapters.where((ch) => ch.index > _lastReadIndex && _lastReadIndex > 0).length;
    return Padding(
      padding: EdgeInsets.fromLTRB(expanded ? 36 : 20, expanded ? 12 : 16, expanded ? 36 : 12, 8),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          Text('Chapters', style: context.text.titleLarge?.copyWith(fontWeight: FontWeight.w600, fontSize: expanded ? 20 : 17)),
          const SizedBox(width: 10),
          Expanded(
            child: Text(
              chapters.isEmpty ? '' : '$read of ${chapters.length} read${newCount > 0 ? ' · $newCount new' : ''}',
              style: TextStyle(fontSize: 13, color: c.onSurfaceVariant),
            ),
          ),
        ]),
        if (chapters.isNotEmpty) ...[
          const SizedBox(height: 10),
          ThinProgress(value: chapters.isEmpty ? 0 : read / chapters.length, height: 6),
        ],
        const SizedBox(height: 12),
        Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
          SizedBox(
            width: expanded ? 280 : 220,
            child: TextField(
              controller: _find,
              onChanged: (v) => setState(() => _query = v),
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search, size: 18),
                hintText: 'Find by title or number',
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        icon: const Icon(Icons.close, size: 16),
                        onPressed: () => setState(() {
                          _find.clear();
                          _query = '';
                        }),
                      ),
              ),
            ),
          ),
          FilterChip(
            label: const Text('Unread'),
            selected: _unreadOnly,
            selectedColor: c.primaryContainer,
            onSelected: (v) => setState(() => _unreadOnly = v),
          ),
          ActionChip(
            avatar: Icon(apiController.sortAsc ? Icons.arrow_upward : Icons.arrow_downward, size: 16),
            label: Text(apiController.sortAsc ? 'Oldest first' : 'Newest first'),
            onPressed: () => apiController.sortAsc = !apiController.sortAsc,
          ),
          ActionChip(
            avatar: Icon(Icons.select_all_rounded, size: 16, color: _rangeMode ? c.primary : null),
            label: Text(_rangeMode ? (_rangeAnchor == null ? 'Tap first chapter' : 'Tap last chapter') : 'Select range'),
            onPressed: () => setState(() {
              _rangeMode = !_rangeMode;
              _rangeAnchor = null;
            }),
          ),
        ]),
      ]),
    );
  }

  List<Widget> _chapterSlivers(BuildContext context) {
    // Chapters are requested only after the details call finishes, so cover that gap too.
    if (apiController.isChaptersLoading || apiController.isLoading) {
      return const [
        SliverToBoxAdapter(child: Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator()))),
      ];
    }
    final list = _visibleChapters();
    final expanded = context.isExpanded;
    final lastIndex = _lastReadIndex;
    final currentUrl = apiController.details?.lastHistory?.url;
    return [
      SliverPadding(
        padding: EdgeInsets.fromLTRB(expanded ? 24 : 4, 0, expanded ? 24 : 4, 32),
        sliver: SliverList.builder(
          itemCount: list.length,
          itemBuilder: (context, i) {
            final ch = list[i];
            final h = _historyFor(ch);
            return _ChapterRow(
              chapter: ch,
              read: h != null && ch.url != currentUrl,
              current: ch.url == currentUrl,
              position: h?.position,
              isNew: lastIndex > 0 && ch.index > lastIndex,
              selected: uiController.selectedChapters.contains(ch.index),
              selecting: uiController.multiSelectMode || _rangeMode,
              onTap: () => (uiController.multiSelectMode || _rangeMode) ? _toggleSelect(ch) : _openChapter(ch),
              onLongPress: () => _toggleSelect(ch),
            );
          },
        ),
      ),
    ];
  }

  Widget _selectionBar(BuildContext context) {
    final c = context.colors;
    final n = uiController.selectedChapters.length;
    return SafeArea(
      child: Container(
        height: 64,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        decoration: BoxDecoration(color: c.surface, border: Border(top: BorderSide(color: c.outline))),
        child: Row(children: [
          Padding(
            padding: const EdgeInsets.only(left: 8),
            child: Text('$n selected', style: const TextStyle(fontWeight: FontWeight.w600)),
          ),
          const Spacer(),
          TextButton(
            onPressed: () => historyController.markAsRead(_selected, widget.source, isRead: true),
            child: const Text('Mark read'),
          ),
          TextButton(
            onPressed: () => historyController.markAsRead(_selected, widget.source, isRead: false),
            child: const Text('Mark unread'),
          ),
          if (offlineSupported)
            TextButton(
              onPressed: () {
                final list = _selected;
                uiController.clearChapterSelection();
                _download(list);
              },
              child: const Text('Download'),
            ),
          IconButton(
            tooltip: 'Select all',
            icon: const Icon(Icons.select_all),
            onPressed: () {
              for (final ch in apiController.chapters ?? <ChapterListItem>[]) {
                uiController.selectedChapters.add(ch.index);
              }
            },
          ),
          IconButton(tooltip: 'Clear selection', icon: const Icon(Icons.close), onPressed: uiController.clearChapterSelection),
        ]),
      ),
    );
  }
}

class _ChapterRow extends StatelessWidget {
  const _ChapterRow({
    required this.chapter,
    required this.read,
    required this.current,
    required this.position,
    required this.isNew,
    required this.selected,
    required this.selecting,
    required this.onTap,
    required this.onLongPress,
  });

  final ChapterListItem chapter;
  final bool read;
  final bool current;
  final double? position;
  final bool isNew;
  final bool selected;
  final bool selecting;
  final VoidCallback onTap;
  final VoidCallback onLongPress;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    final dim = read && !current;
    return Material(
      color: selected
          ? c.primaryContainer
          : current
              ? c.primaryContainer.withValues(alpha: 0.45)
              : Colors.transparent,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        borderRadius: BorderRadius.circular(10),
        onTap: onTap,
        onLongPress: onLongPress,
        child: SizedBox(
          height: 52,
          child: Row(children: [
            const SizedBox(width: 12),
            if (selecting)
              Padding(
                padding: const EdgeInsets.only(right: 12),
                child: Icon(selected ? Icons.check_box_rounded : Icons.check_box_outline_blank_rounded,
                    size: 20, color: selected ? c.primary : c.onSurfaceVariant),
              ),
            SizedBox(
              width: 48,
              child: Text('${chapter.index}',
                  style: TextStyle(
                      fontSize: 13,
                      color: dim ? c.onSurfaceVariant.withValues(alpha: 0.7) : c.onSurfaceVariant,
                      fontFeatures: const [FontFeature.tabularFigures()])),
            ),
            Expanded(
              child: Text(
                chapter.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 14,
                  color: dim ? c.onSurfaceVariant.withValues(alpha: 0.8) : c.onSurface,
                  fontWeight: current || isNew ? FontWeight.w600 : FontWeight.w400,
                ),
              ),
            ),
            if (isNew && !read && !current)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: CountBadge(0, label: 'NEW'),
              ),
            if (current)
              Padding(
                padding: const EdgeInsets.only(left: 8),
                child: Text(
                  'Reading${position != null && position! > 0 ? ' · ${(position! * 100).round()}%' : ''}',
                  style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: c.primary),
                ),
              ),
            if (!context.isCompact && chapter.date.isNotEmpty)
              SizedBox(
                width: 100,
                child: Text(chapter.date,
                    textAlign: TextAlign.right,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: TextStyle(fontSize: 12, color: c.onSurfaceVariant)),
              ),
            if (offlineSupported) DownloadChapterButton(chapter: chapter) else const SizedBox(width: 12),
          ]),
        ),
      ),
    );
  }
}
