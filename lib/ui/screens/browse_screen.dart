import 'dart:async';

import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/search_result.dart';
import 'package:light_novel_reader_client/models/source.dart';
import 'package:light_novel_reader_client/ui/data.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/screens/library_screen.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

enum _Status { searching, done, failed }

class _SourceResult {
  _Status status = _Status.searching;
  List<SearchResult> results = [];
}

/// Opens one source's latest list and in-source search.
Future<void> openSource(BuildContext context, String source) {
  return Navigator.of(context).push(MaterialPageRoute(builder: (_) => SourceScreen(source: source)));
}

void _openResult(BuildContext context, SearchResult r) {
  final inLib = LibraryData.favourite(r.url, r.source);
  openNovel(
    context,
    url: r.url,
    source: r.source,
    additionalProps: r.additionalProps,
    categories: inLib?.categories,
    cacheable: inLib != null,
  );
}

/// Browse: one search box that queries every source in parallel. Results
/// arrive per source, and a failed source can be retried on its own.
class BrowseScreen extends StatefulWidget {
  const BrowseScreen({super.key});

  @override
  State<BrowseScreen> createState() => _BrowseScreenState();
}

class _BrowseScreenState extends State<BrowseScreen> {
  final _controller = TextEditingController();
  final Map<String, _SourceResult> _results = {};
  String _query = '';
  String? _scope; // null = all sources
  bool _hideInLibrary = false;
  late final Worker _handoff;
  int _generation = 0;

  @override
  void initState() {
    super.initState();
    _handoff = ever(browseQuery, (String q) {
      if (q.isEmpty) return;
      _controller.text = q;
      _run(q);
      browseQuery.value = '';
    });
    if (browseQuery.value.isNotEmpty) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        _controller.text = browseQuery.value;
        _run(browseQuery.value);
        browseQuery.value = '';
      });
    }
  }

  @override
  void dispose() {
    _handoff.dispose();
    _controller.dispose();
    super.dispose();
  }

  List<Source> get _searchable => apiController.sources.where((s) => s.filters.isNotEmpty).toList();

  void _run(String query) {
    final q = query.trim();
    if (q.isEmpty) {
      setState(() {
        _query = '';
        _results.clear();
      });
      return;
    }
    uiController.addRecentSearch(q);
    final gen = ++_generation;
    setState(() {
      _query = q;
      _results.clear();
      for (final s in _searchable) {
        _results[s.name] = _SourceResult();
      }
    });
    for (final s in _searchable) {
      _searchSource(s.name, q, gen);
    }
  }

  Future<void> _searchSource(String source, String q, int gen) async {
    final entry = _results[source];
    if (entry == null) return;
    setState(() => entry.status = _Status.searching);
    try {
      final res = await client.search(source, query: q).timeout(const Duration(seconds: 45));
      if (gen != _generation || !mounted) return;
      setState(() {
        entry.results = res?.results ?? [];
        entry.status = _Status.done;
      });
    } catch (_) {
      if (gen != _generation || !mounted) return;
      setState(() => entry.status = _Status.failed);
    }
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final pad = compact ? 16.0 : 32.0;
    return Obx(() {
      final sources = apiController.sources;
      final main = ListView(
        padding: EdgeInsets.fromLTRB(0, compact ? 12 : 28, 0, 24),
        children: [
          if (!compact)
            Padding(
              padding: EdgeInsets.fromLTRB(pad, 0, pad, 16),
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                Text('Browse', style: context.text.headlineSmall?.copyWith(fontWeight: FontWeight.w700, fontSize: 26)),
                const SizedBox(height: 4),
                Text('Search every installed source at once. Results arrive as each source answers.',
                    style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
              ]),
            ),
          Padding(
            padding: EdgeInsets.symmetric(horizontal: pad),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              onSubmitted: _run,
              decoration: InputDecoration(
                prefixIcon: const Icon(Icons.search),
                hintText: 'Search all sources',
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(99)),
                enabledBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide: BorderSide(color: context.colors.outline),
                ),
                focusedBorder: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(99),
                  borderSide: BorderSide(color: context.colors.primary, width: 2),
                ),
                suffixIcon: _query.isEmpty
                    ? null
                    : IconButton(
                        tooltip: 'Clear',
                        icon: const Icon(Icons.close),
                        onPressed: () {
                          _controller.clear();
                          _run('');
                        },
                      ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          if (_query.isEmpty) ..._idle(context, sources, pad) else ..._resultsView(context, pad),
        ],
      );
      if (compact || _query.isEmpty) return main;
      return Row(children: [
        Expanded(child: main),
        _SourcesPanel(results: _results, onRetry: (s) => _searchSource(s, _query, _generation)),
      ]);
    });
  }

  List<Widget> _idle(BuildContext context, List<Source> sources, double pad) {
    final pinned = uiController.pinnedSources;
    final ordered = [...sources]..sort((a, b) {
        final pa = pinned.contains(a.name) ? 0 : 1;
        final pb = pinned.contains(b.name) ? 0 : 1;
        return pa != pb ? pa.compareTo(pb) : a.name.toLowerCase().compareTo(b.name.toLowerCase());
      });
    return [
      if (uiController.recentSearches.isNotEmpty)
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 0, pad, 8),
          child: Wrap(spacing: 8, runSpacing: 8, crossAxisAlignment: WrapCrossAlignment.center, children: [
            Text('Recent', style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
            for (final q in uiController.recentSearches)
              ActionChip(
                label: Text(q),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                onPressed: () {
                  _controller.text = q;
                  _run(q);
                },
              ),
            TextButton(onPressed: uiController.clearRecentSearches, child: const Text('Clear')),
          ]),
        ),
      SectionLabel('Sources',
          padding: EdgeInsets.fromLTRB(pad, 16, pad - 8, 6),
          trailing: IconButton(
            tooltip: 'Refresh sources',
            icon: const Icon(Icons.refresh, size: 18),
            onPressed: apiController.fetchSources,
          )),
      if (apiController.isLoading && sources.isEmpty)
        const Padding(padding: EdgeInsets.all(32), child: Center(child: CircularProgressIndicator())),
      if (!apiController.isLoading && sources.isEmpty)
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad, vertical: 16),
          child: Text('No sources installed on the server.', style: TextStyle(color: context.colors.onSurfaceVariant)),
        ),
      for (final s in ordered)
        ListTile(
          contentPadding: EdgeInsets.symmetric(horizontal: pad - 4),
          leading: _SourceIcon(name: s.name, size: 40),
          title: Text(s.name),
          subtitle: Text([
            if (pinned.contains(s.name)) 'Pinned',
            s.filters.isEmpty ? 'Latest only' : '${s.filters.length} filters',
          ].join(' · ')),
          trailing: IconButton(
            tooltip: pinned.contains(s.name) ? 'Unpin source' : 'Pin source',
            icon: Icon(pinned.contains(s.name) ? Icons.star_rounded : Icons.star_border_rounded,
                color: pinned.contains(s.name) ? context.colors.primary : null),
            onPressed: () => uiController.togglePinnedSource(s.name),
          ),
          onTap: () => openSource(context, s.name),
        ),
    ];
  }

  List<Widget> _resultsView(BuildContext context, double pad) {
    final compact = context.isCompact;
    final names = _results.keys.toList();
    final visible = names.where((n) => _scope == null || _scope == n).toList();
    final done = visible.where((n) {
      final r = _results[n]!;
      return r.status == _Status.done && _filtered(r.results).isNotEmpty;
    }).toList();
    final searching = visible.where((n) => _results[n]!.status == _Status.searching).toList();
    final empty = visible.where((n) => _results[n]!.status == _Status.done && _filtered(_results[n]!.results).isEmpty).toList();
    final failed = visible.where((n) => _results[n]!.status == _Status.failed).toList();
    return [
      SizedBox(
        height: 44,
        child: ListView(
          scrollDirection: Axis.horizontal,
          padding: EdgeInsets.symmetric(horizontal: pad),
          children: [
            // First, so it stays reachable when the source chips overflow (mouse can't drag-scroll this row).
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: FilterChip(
                label: const Text('Hide novels in library'),
                selected: _hideInLibrary,
                selectedColor: context.colors.primaryContainer,
                onSelected: (v) => setState(() => _hideInLibrary = v),
              ),
            ),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: ChoiceChip(
                label: Text('All sources · ${names.length}'),
                selected: _scope == null,
                labelStyle: TextStyle(color: _scope == null ? context.colors.surfaceContainer : null),
                onSelected: (_) => setState(() => _scope = null),
              ),
            ),
            for (final n in names)
              Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(n),
                  selected: _scope == n,
                  labelStyle: TextStyle(color: _scope == n ? context.colors.surfaceContainer : null),
                  onSelected: (_) => setState(() => _scope = _scope == n ? null : n),
                ),
              ),
          ],
        ),
      ),
      for (final n in done) _group(context, n, _filtered(_results[n]!.results), pad, compact),
      for (final n in searching)
        Padding(
          padding: EdgeInsets.fromLTRB(pad, 18, pad, 0),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            _groupHeader(context, n, 'Searching…'),
            const SizedBox(height: 10),
            Row(children: [
              for (var i = 0; i < (compact ? 3 : 6); i++) ...[
                if (i > 0) const SizedBox(width: 10),
                Container(
                  width: compact ? 100 : 130,
                  height: compact ? 150 : 195,
                  decoration: BoxDecoration(color: context.colors.surfaceContainerHigh, borderRadius: BorderRadius.circular(10)),
                ),
              ],
            ]),
          ]),
        ),
      if (empty.isNotEmpty || failed.isNotEmpty)
        Container(
          margin: EdgeInsets.fromLTRB(pad, 20, pad, 0),
          padding: const EdgeInsets.all(12),
          decoration: BoxDecoration(color: context.colors.surface, borderRadius: BorderRadius.circular(12)),
          child: Wrap(crossAxisAlignment: WrapCrossAlignment.center, spacing: 4, children: [
            if (empty.isNotEmpty)
              Text('No results from ${empty.join(', ')}.', style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
            for (final f in failed) ...[
              Text(' $f didn’t answer.', style: TextStyle(fontSize: 13, color: context.colors.onSurfaceVariant)),
              TextButton(onPressed: () => _searchSource(f, _query, _generation), child: const Text('Retry')),
            ],
          ]),
        ),
    ];
  }

  List<SearchResult> _filtered(List<SearchResult> r) =>
      _hideInLibrary ? r.where((e) => LibraryData.favourite(e.url, e.source) == null).toList() : r;

  Widget _groupHeader(BuildContext context, String source, String status) {
    return Row(children: [
      _SourceIcon(name: source, size: 22),
      const SizedBox(width: 8),
      Text(source, style: const TextStyle(fontSize: 15, fontWeight: FontWeight.w600)),
      const SizedBox(width: 8),
      Text(status, style: TextStyle(fontSize: 12, color: context.colors.onSurfaceVariant)),
      const Spacer(),
      TextButton(onPressed: () => openSource(context, source), child: const Text('Open source')),
    ]);
  }

  Widget _group(BuildContext context, String source, List<SearchResult> items, double pad, bool compact) {
    final w = compact ? 108.0 : 140.0;
    return Padding(
      padding: EdgeInsets.only(top: 18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Padding(
          padding: EdgeInsets.symmetric(horizontal: pad),
          child: _groupHeader(context, source, '${items.length} results'),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: w * 1.5 + 44,
          child: ListView.separated(
            scrollDirection: Axis.horizontal,
            padding: EdgeInsets.symmetric(horizontal: pad),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(width: 12),
            itemBuilder: (context, i) => SizedBox(width: w, child: ResultTile(result: items[i])),
          ),
        ),
      ]),
    );
  }
}

class ResultTile extends StatelessWidget {
  const ResultTile({super.key, required this.result});
  final SearchResult result;

  @override
  Widget build(BuildContext context) {
    final inLib = LibraryData.favourite(result.url, result.source) != null;
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: () => _openResult(context, result),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        AspectRatio(
          aspectRatio: 2 / 3,
          child: CoverImage(
            cover: result.cover,
            title: result.title,
            topLeft: inLib
                ? Container(
                    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
                    decoration: BoxDecoration(color: Colors.black.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(5)),
                    child: const Text('In library', style: TextStyle(fontSize: 10, fontWeight: FontWeight.w600, color: Colors.white)),
                  )
                : null,
          ),
        ),
        const SizedBox(height: 6),
        Text(result.title, maxLines: 2, overflow: TextOverflow.ellipsis, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600)),
      ]),
    );
  }
}

class _SourceIcon extends StatelessWidget {
  const _SourceIcon({required this.name, required this.size});
  final String name;
  final double size;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: BorderRadius.circular(size / 4),
      child: SizedBox(
        width: size,
        height: size,
        child: Image.network(
          '${client.baseUrl}/proxy/icon?source=${Uri.encodeComponent(name)}',
          fit: BoxFit.cover,
          errorBuilder: (_, __, ___) => Container(
            color: coverTint(name),
            alignment: Alignment.center,
            child: Text(name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(fontSize: size * 0.42, fontWeight: FontWeight.w700, color: const Color(0xFFF4EEE6))),
          ),
        ),
      ),
    );
  }
}

class _SourcesPanel extends StatelessWidget {
  const _SourcesPanel({required this.results, required this.onRetry});
  final Map<String, _SourceResult> results;
  final void Function(String) onRetry;

  @override
  Widget build(BuildContext context) {
    final c = context.colors;
    return Container(
      width: 300,
      decoration: BoxDecoration(border: Border(left: BorderSide(color: c.outline))),
      child: ListView(padding: const EdgeInsets.fromLTRB(20, 28, 20, 20), children: [
        Row(children: [
          const Expanded(child: Text('Sources', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600))),
          Text('${results.length} searched', style: TextStyle(fontSize: 13, color: c.onSurfaceVariant)),
        ]),
        const SizedBox(height: 12),
        for (final e in results.entries)
          Container(
            margin: const EdgeInsets.only(bottom: 8),
            padding: const EdgeInsets.all(10),
            decoration: BoxDecoration(color: c.surface, borderRadius: BorderRadius.circular(12), border: Border.all(color: c.outline)),
            child: Row(children: [
              _SourceIcon(name: e.key, size: 32),
              const SizedBox(width: 12),
              Expanded(
                child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(e.key, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600)),
                  Text(
                    switch (e.value.status) {
                      _Status.searching => 'Searching…',
                      _Status.failed => 'Didn’t answer',
                      _Status.done => e.value.results.isEmpty ? 'No results' : '${e.value.results.length} results',
                    },
                    style: TextStyle(fontSize: 12, color: c.onSurfaceVariant),
                  ),
                ]),
              ),
              if (e.value.status == _Status.failed) TextButton(onPressed: () => onRetry(e.key), child: const Text('Retry'))
              else TextButton(onPressed: () => openSource(context, e.key), child: const Text('Latest')),
            ]),
          ),
        const SizedBox(height: 12),
        if (authController.auth.isAdmin)
          OutlinedButton(onPressed: apiController.updateSources, child: const Text('Update source plugins')),
      ]),
    );
  }
}

/// A single source: latest novels, with search inside that source.
class SourceScreen extends StatefulWidget {
  const SourceScreen({super.key, required this.source});
  final String source;

  @override
  State<SourceScreen> createState() => _SourceScreenState();
}

class _SourceScreenState extends State<SourceScreen> {
  final _controller = TextEditingController();
  final _scroll = ScrollController();
  final List<SearchResult> _items = [];
  String _query = '';
  int _page = 0;
  int? _lastPage;
  bool _loading = false;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    _scroll.addListener(() {
      if (_scroll.position.pixels > _scroll.position.maxScrollExtent - 600) _load();
    });
    _load(reset: true);
  }

  @override
  void dispose() {
    _scroll.dispose();
    _controller.dispose();
    super.dispose();
  }

  Future<void> _load({bool reset = false}) async {
    if (_loading) return;
    if (!reset && _lastPage != null && _page >= _lastPage!) return;
    setState(() {
      _loading = true;
      _failed = false;
      if (reset) {
        _items.clear();
        _page = 0;
        _lastPage = null;
      }
    });
    final next = _page + 1;
    try {
      if (_query.isEmpty) {
        final latest = await client.getLatest(widget.source, page: next);
        _items.addAll(latest?.results ?? []);
        _lastPage = latest?.lastPage ?? next;
      } else {
        final res = await client.search(widget.source, query: _query, page: next);
        _items.addAll(res?.results ?? []);
        _lastPage = res?.lastPage ?? next;
      }
      _page = next;
    } catch (_) {
      _failed = true;
    }
    if (mounted) setState(() => _loading = false);
  }

  @override
  Widget build(BuildContext context) {
    final compact = context.isCompact;
    final pinned = uiController.pinnedSources.contains(widget.source);
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.source),
        actions: [
          IconButton(
            tooltip: pinned ? 'Unpin source' : 'Pin source',
            icon: Icon(pinned ? Icons.star_rounded : Icons.star_border_rounded),
            onPressed: () => setState(() => uiController.togglePinnedSource(widget.source)),
          ),
        ],
      ),
      body: CustomScrollView(controller: _scroll, slivers: [
        SliverToBoxAdapter(
          child: Padding(
            padding: EdgeInsets.fromLTRB(compact ? 16 : 32, 8, compact ? 16 : 32, 12),
            child: TextField(
              controller: _controller,
              textInputAction: TextInputAction.search,
              decoration: InputDecoration(prefixIcon: const Icon(Icons.search), hintText: 'Search ${widget.source}'),
              onSubmitted: (v) {
                _query = v.trim();
                _load(reset: true);
              },
            ),
          ),
        ),
        SliverToBoxAdapter(
          child: SectionLabel(_query.isEmpty ? 'Latest' : 'Results for “$_query”',
              padding: EdgeInsets.fromLTRB(compact ? 16 : 32, 4, 16, 8)),
        ),
        SliverPadding(
          padding: EdgeInsets.symmetric(horizontal: compact ? 16 : 32),
          sliver: SliverGrid(
            gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
              maxCrossAxisExtent: compact ? 130 : 170,
              mainAxisSpacing: 16,
              crossAxisSpacing: 12,
              childAspectRatio: 0.52,
            ),
            delegate: SliverChildBuilderDelegate((context, i) => ResultTile(result: _items[i]), childCount: _items.length),
          ),
        ),
        SliverToBoxAdapter(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: Center(
              child: _loading
                  ? const CircularProgressIndicator()
                  : _failed
                      ? TextButton(onPressed: _load, child: const Text('Couldn’t load. Retry'))
                      : _items.isEmpty
                          ? Text('Nothing found', style: TextStyle(color: context.colors.onSurfaceVariant))
                          : const SizedBox.shrink(),
            ),
          ),
        ),
      ]),
    );
  }
}
