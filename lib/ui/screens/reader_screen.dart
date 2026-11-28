import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:get/get.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/chapter_url_pagination.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/models/history.dart';
import 'package:light_novel_reader_client/themes/app_theme.dart';
import 'package:light_novel_reader_client/ui/layout.dart';
import 'package:light_novel_reader_client/ui/widgets/common.dart';

/// Distraction-free reader. Desktop gets a top bar, a settings side panel,
/// a draggable scrollbar and keyboard shortcuts. Phones get tap zones and
/// slide-in bars with a progress slider.
class ReaderScreen extends StatefulWidget {
  const ReaderScreen({super.key, required this.source});
  final String source;

  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  final _scroll = ScrollController();
  final _focus = FocusNode();
  final _scaffoldKey = GlobalKey<ScaffoldState>();
  Timer? _saveTimer;
  late Worker _chapterWorker;
  bool _showBars = true;
  bool _settingsOpen = false;
  double _progress = 0;
  double _lastOffset = 0;
  bool _restoring = false;
  Offset? _downAt;
  DateTime _downTime = DateTime.now();

  @override
  void initState() {
    super.initState();
    _scroll.addListener(_onScroll);
    _chapterWorker = ever(apiController.chapterRx, (_) {
      WidgetsBinding.instance.addPostFrameCallback((_) => _restorePosition());
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => _restorePosition());
  }

  @override
  void dispose() {
    _saveTimer?.cancel();
    _chapterWorker.dispose();
    _scroll.dispose();
    _focus.dispose();
    super.dispose();
  }

  // ---- Position ----------------------------------------------------------

  Future<void> _restorePosition() async {
    final chapter = apiController.chapter;
    if (chapter == null) return;
    final History? h = historyController.novelhistory.firstWhereOrNull((h) => h.url == chapter.url);
    final ratio = (h?.position ?? 0.0).toDouble();
    for (int i = 0; i < 20; i++) {
      if (!mounted) return;
      if (_scroll.hasClients && _scroll.position.maxScrollExtent > 0) {
        _restoring = true;
        _scroll.jumpTo((ratio >= 0.99 ? 0.0 : ratio) * _scroll.position.maxScrollExtent);
        _restoring = false;
        _updateProgress();
        return;
      }
      if (_scroll.hasClients && ratio == 0) return;
      await Future.delayed(const Duration(milliseconds: 50));
    }
  }

  void _updateProgress() {
    if (!_scroll.hasClients) return;
    final max = _scroll.position.maxScrollExtent;
    final p = max <= 0 ? 1.0 : (_scroll.offset / max).clamp(0.0, 1.0);
    if ((p - _progress).abs() > 0.002) setState(() => _progress = p);
  }

  void _onScroll() {
    _updateProgress();
    final cur = _scroll.offset;
    if (!_restoring && context.isCompact && _showBars && (cur - _lastOffset).abs() > 4 && !_settingsOpen) {
      setState(() => _showBars = false);
    }
    _lastOffset = cur;

    final ChapterListItem? meta = _currentMeta;
    if (apiController.details == null || apiController.chapter == null || meta == null) return;
    _saveTimer?.cancel();
    _saveTimer = Timer(const Duration(milliseconds: 400), () {
      historyController.addToHistory(
        novel: apiController.details!,
        chapter: meta,
        source: widget.source,
        page: 0,
        position: _progress,
      );
    });
  }

  ChapterListItem? get _currentMeta =>
      apiController.chapters?.firstWhereOrNull((c) => c.url == apiController.chapter?.url);

  // ---- Navigation --------------------------------------------------------

  void _goTo(ChapterUrlPagination? page) {
    if (page == null || apiController.isChapterLoading) return;
    _saveTimer?.cancel();
    apiController.fetchChapter(page.url, source: widget.source, additionalProps: page.additionalProps);
  }

  void _openChapter(ChapterListItem c) {
    Navigator.of(context).maybePop();
    apiController.fetchChapter(c.url, source: widget.source, additionalProps: c.additionalProps);
  }

  void _pageBy(double fraction) {
    if (!_scroll.hasClients) return;
    final target = (_scroll.offset + _scroll.position.viewportDimension * fraction)
        .clamp(0.0, _scroll.position.maxScrollExtent);
    _scroll.animateTo(target, duration: const Duration(milliseconds: 220), curve: Curves.easeOut);
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent e) {
    if (e is! KeyDownEvent && e is! KeyRepeatEvent) return KeyEventResult.ignored;
    final k = e.logicalKey;
    final chapter = apiController.chapter;
    if (k == LogicalKeyboardKey.arrowRight) {
      _goTo(chapter?.nextPage);
    } else if (k == LogicalKeyboardKey.arrowLeft) {
      _goTo(chapter?.previousPage);
    } else if (k == LogicalKeyboardKey.space || k == LogicalKeyboardKey.pageDown) {
      _pageBy(HardwareKeyboard.instance.isShiftPressed ? -0.9 : 0.9);
    } else if (k == LogicalKeyboardKey.pageUp) {
      _pageBy(-0.9);
    } else if (k == LogicalKeyboardKey.keyT) {
      final themes = ReaderTheme.values;
      uiController.readerTheme = themes[(uiController.readerTheme.index + 1) % themes.length];
    } else if (k == LogicalKeyboardKey.escape) {
      if (_settingsOpen) {
        setState(() => _settingsOpen = false);
      } else {
        Navigator.of(context).maybePop();
      }
    } else if (offlineSupported && uiController.volumeKeyPaging && k == LogicalKeyboardKey.audioVolumeDown) {
      _pageBy(0.9);
    } else if (offlineSupported && uiController.volumeKeyPaging && k == LogicalKeyboardKey.audioVolumeUp) {
      _pageBy(-0.9);
    } else {
      return KeyEventResult.ignored;
    }
    return KeyEventResult.handled;
  }

  // ---- Build -------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    return Obx(() {
      final palette = ReaderPalette.of(uiController.readerTheme);
      final compact = context.isCompact;
      final theme = Theme.of(context).copyWith(
        brightness: palette.brightness,
        scaffoldBackgroundColor: palette.background,
        iconTheme: IconThemeData(color: palette.text),
        colorScheme: Theme.of(context).colorScheme.copyWith(
              brightness: palette.brightness,
              surface: palette.sheet,
              onSurface: palette.text,
              onSurfaceVariant: palette.muted,
              outline: palette.line,
            ),
      );
      return Theme(
        data: theme,
        child: Focus(
          focusNode: _focus,
          autofocus: true,
          onKeyEvent: _onKey,
          child: Scaffold(
            key: _scaffoldKey,
            backgroundColor: palette.background,
            drawer: _chapterDrawer(context, palette),
            // The drawer takes keyboard focus; hand it back so the shortcuts keep working.
            onDrawerChanged: (open) {
              if (!open) _focus.requestFocus();
            },
            body: compact ? _mobileBody(context, palette) : _desktopBody(context, palette),
          ),
        ),
      );
    });
  }

  String get _timeLeft {
    final words = (apiController.chapter?.content.length ?? 0) / 5.5;
    final mins = (words * (1 - _progress) / 230).ceil();
    return mins <= 1 ? '1 min left' : '$mins min left';
  }

  Widget _desktopBody(BuildContext context, ReaderPalette p) {
    final chapter = apiController.chapter;
    final meta = _currentMeta;
    return Column(children: [
      Container(
        height: 56,
        padding: const EdgeInsets.symmetric(horizontal: 8),
        decoration: BoxDecoration(color: p.bar, border: Border(bottom: BorderSide(color: p.line))),
        child: Row(children: [
          IconButton(tooltip: 'Back (Esc)', icon: Icon(Icons.arrow_back, color: p.text), onPressed: () => Navigator.of(context).maybePop()),
          IconButton(
            tooltip: 'Chapters',
            icon: Icon(Icons.format_list_bulleted_rounded, color: p.text),
            onPressed: () => _scaffoldKey.currentState?.openDrawer(),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(apiController.details?.title ?? chapter?.novelTitle ?? '',
                  maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.muted)),
              Text(
                meta != null ? 'Ch ${meta.index} · ${chapter?.title ?? ''}' : (chapter?.title ?? 'Loading…'),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text),
              ),
            ]),
          ),
          Text('${(_progress * 100).round()}% · $_timeLeft', style: TextStyle(fontSize: 12, color: p.muted)),
          const SizedBox(width: 12),
          IconButton(
            tooltip: 'Previous chapter (←)',
            icon: Icon(Icons.chevron_left_rounded, color: chapter?.previousPage == null ? p.line : p.text),
            onPressed: chapter?.previousPage == null ? null : () => _goTo(chapter!.previousPage),
          ),
          IconButton(
            tooltip: 'Next chapter (→)',
            icon: Icon(Icons.chevron_right_rounded, color: chapter?.nextPage == null ? p.line : p.text),
            onPressed: chapter?.nextPage == null ? null : () => _goTo(chapter!.nextPage),
          ),
          if (chapter?.fullUrl != null)
            IconButton(
              tooltip: 'Open in browser',
              icon: Icon(Icons.open_in_new_rounded, size: 20, color: p.text),
              onPressed: () => openExternal(chapter!.fullUrl),
            ),
          const SizedBox(width: 4),
          TextButton(
            style: TextButton.styleFrom(
              foregroundColor: _settingsOpen ? Theme.of(context).colorScheme.primary : p.text,
              textStyle: const TextStyle(fontWeight: FontWeight.w700, fontSize: 16),
            ),
            onPressed: () => setState(() => _settingsOpen = !_settingsOpen),
            child: const Text('Aa'),
          ),
          const SizedBox(width: 4),
        ]),
      ),
      ThinProgress(value: _progress, height: 2),
      Expanded(
        child: Row(children: [
          Expanded(
            child: Stack(children: [
              _content(context, p, horizontalPad: 48),
              Positioned(top: 0, bottom: 0, right: 4, child: _DragBar(controller: _scroll, palette: p, progress: _progress)),
            ]),
          ),
          AnimatedContainer(
            duration: const Duration(milliseconds: 180),
            width: _settingsOpen ? 320 : 0,
            decoration: BoxDecoration(color: p.sheet, border: Border(left: BorderSide(color: p.line))),
            child: _settingsOpen
                ? OverflowBox(
                    alignment: Alignment.topLeft,
                    minWidth: 320,
                    maxWidth: 320,
                    child: _ReaderSettings(palette: p, onClose: () {
                      setState(() => _settingsOpen = false);
                      _focus.requestFocus();
                    }),
                  )
                : null,
          ),
        ]),
      ),
    ]);
  }

  Widget _mobileBody(BuildContext context, ReaderPalette p) {
    final chapter = apiController.chapter;
    final meta = _currentMeta;
    final top = MediaQuery.paddingOf(context).top;
    return Stack(children: [
      Listener(
        behavior: HitTestBehavior.translucent,
        onPointerDown: (e) {
          _downAt = e.position;
          _downTime = DateTime.now();
        },
        onPointerUp: (e) {
          final start = _downAt;
          if (start == null || (e.position - start).distance > 12) return;
          if (DateTime.now().difference(_downTime).inMilliseconds > 350) return;
          final w = MediaQuery.sizeOf(context).width;
          final x = e.position.dx;
          if (x < w * 0.28) {
            _pageBy(-0.9);
          } else if (x > w * 0.72) {
            _pageBy(0.9);
          } else {
            setState(() => _showBars = !_showBars);
          }
        },
        child: Padding(padding: EdgeInsets.only(top: top), child: _content(context, p, horizontalPad: 22)),
      ),
      // Top bar
      AnimatedPositioned(
        duration: const Duration(milliseconds: 180),
        top: _showBars ? 0 : -(top + 64),
        left: 0,
        right: 0,
        child: Container(
          padding: EdgeInsets.only(top: top),
          decoration: BoxDecoration(color: p.bar, border: Border(bottom: BorderSide(color: p.line))),
          child: SizedBox(
            height: 56,
            child: Row(children: [
              IconButton(icon: Icon(Icons.arrow_back, color: p.text), onPressed: () => Navigator.of(context).maybePop()),
              Expanded(
                child: Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: [
                  Text(apiController.details?.title ?? '',
                      maxLines: 1, overflow: TextOverflow.ellipsis, style: TextStyle(fontSize: 12, color: p.muted)),
                  Text(meta != null ? 'Ch ${meta.index} · ${chapter?.title ?? ''}' : (chapter?.title ?? ''),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: p.text)),
                ]),
              ),
              if (chapter?.fullUrl != null)
                IconButton(icon: Icon(Icons.open_in_new_rounded, size: 20, color: p.text), onPressed: () => openExternal(chapter!.fullUrl)),
            ]),
          ),
        ),
      ),
      // Bottom bar
      AnimatedPositioned(
        duration: const Duration(milliseconds: 180),
        bottom: _showBars ? 0 : -160,
        left: 0,
        right: 0,
        child: Container(
          decoration: BoxDecoration(color: p.bar, border: Border(top: BorderSide(color: p.line))),
          child: SafeArea(
            top: false,
            child: Column(mainAxisSize: MainAxisSize.min, children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 8, 0),
                child: Row(children: [
                  IconButton(
                    icon: Icon(Icons.skip_previous_rounded, color: chapter?.previousPage == null ? p.line : p.text),
                    onPressed: chapter?.previousPage == null ? null : () => _goTo(chapter!.previousPage),
                  ),
                  Expanded(
                    child: Slider(
                      value: _progress,
                      onChanged: (v) {
                        if (_scroll.hasClients) _scroll.jumpTo(v * _scroll.position.maxScrollExtent);
                      },
                    ),
                  ),
                  IconButton(
                    icon: Icon(Icons.skip_next_rounded, color: chapter?.nextPage == null ? p.line : p.text),
                    onPressed: chapter?.nextPage == null ? null : () => _goTo(chapter!.nextPage),
                  ),
                ]),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 0, 8, 4),
                child: Row(mainAxisAlignment: MainAxisAlignment.spaceAround, children: [
                  _barAction(Icons.format_list_bulleted_rounded, 'Chapters', p, () => _scaffoldKey.currentState?.openDrawer()),
                  _barAction(Icons.text_fields_rounded, 'Text', p, () => _openMobileSettings(context, p)),
                  _barAction(
                    uiController.readerTheme == ReaderTheme.paper || uiController.readerTheme == ReaderTheme.sepia
                        ? Icons.dark_mode_outlined
                        : Icons.light_mode_outlined,
                    'Theme',
                    p,
                    () {
                      final themes = ReaderTheme.values;
                      uiController.readerTheme = themes[(uiController.readerTheme.index + 1) % themes.length];
                    },
                  ),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: Text('${(_progress * 100).round()}%', style: TextStyle(fontSize: 12, color: p.muted)),
                  ),
                ]),
              ),
            ]),
          ),
        ),
      ),
    ]);
  }

  Widget _barAction(IconData icon, String label, ReaderPalette p, VoidCallback onTap) {
    return InkWell(
      borderRadius: BorderRadius.circular(10),
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
        child: Column(mainAxisSize: MainAxisSize.min, children: [
          Icon(icon, size: 22, color: p.text),
          const SizedBox(height: 2),
          Text(label, style: TextStyle(fontSize: 11, color: p.muted)),
        ]),
      ),
    );
  }

  Future<void> _openMobileSettings(BuildContext context, ReaderPalette p) async {
    setState(() => _settingsOpen = true);
    await showModalBottomSheet(
      context: context,
      backgroundColor: p.sheet,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (_) => Theme(
        data: Theme.of(context),
        child: _ReaderSettings(palette: p, compact: true),
      ),
    );
    if (mounted) setState(() => _settingsOpen = false);
  }

  Widget _content(BuildContext context, ReaderPalette p, {required double horizontalPad}) {
    final chapter = apiController.chapter;
    // The chapter is fetched only after details and the chapter list arrive, so all three count as loading.
    final loading = apiController.isChapterLoading || apiController.isChaptersLoading || apiController.isLoading;
    if (loading || chapter == null) {
      return Center(
        child: loading
            ? CircularProgressIndicator(color: Theme.of(context).colorScheme.primary)
            : Text('Couldn’t load this chapter.', style: TextStyle(color: p.muted)),
      );
    }
    final meta = _currentMeta;
    final serif = uiController.readerSerif;
    final style = (serif ? GoogleFonts.literata() : GoogleFonts.inter()).copyWith(
      fontSize: uiController.fontSize,
      height: uiController.lineHeight,
      color: p.text,
    );
    final paragraphs = chapter.content.split(RegExp(r'\n+')).map((s) => s.trim()).where((s) => s.isNotEmpty).toList();
    return ScrollConfiguration(
      behavior: ScrollConfiguration.of(context).copyWith(scrollbars: false),
      child: SingleChildScrollView(
        controller: _scroll,
        padding: EdgeInsets.fromLTRB(horizontalPad, context.isCompact ? 72 : 48, horizontalPad, context.isCompact ? 140 : 64),
        child: Center(
          child: ConstrainedBox(
            constraints: BoxConstraints(maxWidth: uiController.readerColumnWidth),
            child: SelectionArea(
              child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                if (meta != null)
                  Text('CHAPTER ${meta.index}',
                      style: TextStyle(fontSize: 12, letterSpacing: 1.4, fontWeight: FontWeight.w600, color: p.muted)),
                const SizedBox(height: 8),
                Text(chapter.title,
                    style: (serif ? GoogleFonts.literata() : GoogleFonts.inter())
                        .copyWith(fontSize: uiController.fontSize * 1.45, fontWeight: FontWeight.w600, height: 1.25, color: p.text)),
                const SizedBox(height: 28),
                for (final para in paragraphs)
                  Padding(
                    padding: EdgeInsets.only(bottom: uiController.fontSize * 0.9),
                    child: Text(para, style: style, textAlign: uiController.readerJustify ? TextAlign.justify : TextAlign.start),
                  ),
                const SizedBox(height: 32),
                _endCard(context, p),
              ]),
            ),
          ),
        ),
      ),
    );
  }

  Widget _endCard(BuildContext context, ReaderPalette p) {
    final next = apiController.chapter?.nextPage;
    final meta = _currentMeta;
    final nextMeta = meta == null ? null : apiController.chapters?.firstWhereOrNull((c) => c.index == meta.index + 1);
    return Container(
      width: double.infinity,
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: p.sheet, borderRadius: BorderRadius.circular(14), border: Border.all(color: p.line)),
      child: next == null
          ? Column(children: [
              Text('You’re all caught up', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
              const SizedBox(height: 4),
              Text('This is the latest chapter available.', style: TextStyle(color: p.muted)),
            ])
          : Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text('UP NEXT', style: TextStyle(fontSize: 11, letterSpacing: 1.2, fontWeight: FontWeight.w600, color: p.muted)),
              const SizedBox(height: 6),
              Text(nextMeta != null ? 'Ch ${nextMeta.index} · ${nextMeta.title}' : 'Next chapter',
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
              const SizedBox(height: 14),
              SizedBox(
                width: double.infinity,
                height: 46,
                child: FilledButton(onPressed: () => _goTo(next), child: const Text('Next chapter')),
              ),
            ]),
    );
  }

  Widget _chapterDrawer(BuildContext context, ReaderPalette p) {
    final chapters = [...(apiController.chapters ?? <ChapterListItem>[])]..sort((a, b) => a.index.compareTo(b.index));
    final current = apiController.chapter?.url;
    final currentIdx = chapters.indexWhere((c) => c.url == current);
    return Drawer(
      backgroundColor: p.sheet,
      width: 340,
      child: SafeArea(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 16, 20, 8),
            child: Text(apiController.details?.title ?? 'Chapters',
                maxLines: 2, style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text)),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 0, 20, 8),
            child: Text('${chapters.length} chapters', style: TextStyle(fontSize: 12, color: p.muted)),
          ),
          Divider(height: 1, color: p.line),
          Expanded(
            child: ListView.builder(
              controller: ScrollController(initialScrollOffset: currentIdx > 4 ? (currentIdx - 4) * 48.0 : 0),
              itemCount: chapters.length,
              itemExtent: 48,
              itemBuilder: (context, i) {
                final c = chapters[i];
                final isCurrent = c.url == current;
                final read = historyController.novelhistory.any((h) => h.url == c.url);
                return ListTile(
                  dense: true,
                  selected: isCurrent,
                  selectedTileColor: Theme.of(context).colorScheme.primary.withValues(alpha: 0.12),
                  leading: SizedBox(
                    width: 36,
                    child: Text('${c.index}', style: TextStyle(fontSize: 12, color: p.muted)),
                  ),
                  minLeadingWidth: 36,
                  title: Text(c.title,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: TextStyle(
                        color: isCurrent ? Theme.of(context).colorScheme.primary : (read ? p.muted : p.text),
                        fontWeight: isCurrent ? FontWeight.w600 : FontWeight.w400,
                      )),
                  onTap: () => _openChapter(c),
                );
              },
            ),
          ),
        ]),
      ),
    );
  }
}

/// Vertical drag bar for desktop: drag the thumb or click the track to jump.
class _DragBar extends StatelessWidget {
  const _DragBar({required this.controller, required this.palette, required this.progress});
  final ScrollController controller;
  final ReaderPalette palette;
  final double progress;

  void _jump(double dy, double height) {
    if (!controller.hasClients) return;
    final r = (dy / height).clamp(0.0, 1.0);
    controller.jumpTo(r * controller.position.maxScrollExtent);
  }

  @override
  Widget build(BuildContext context) {
    final accent = Theme.of(context).colorScheme.primary;
    return LayoutBuilder(builder: (context, box) {
      final h = box.maxHeight - 32;
      const thumb = 44.0;
      return GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: (d) => _jump(d.localPosition.dy - 16, h),
        onVerticalDragUpdate: (d) => _jump(d.localPosition.dy - 16, h),
        child: MouseRegion(
          cursor: SystemMouseCursors.grab,
          child: SizedBox(
            width: 18,
            child: Stack(children: [
              Positioned(
                top: 16,
                bottom: 16,
                left: 7,
                child: Container(width: 4, decoration: BoxDecoration(color: palette.line, borderRadius: BorderRadius.circular(2))),
              ),
              Positioned(
                top: 16,
                left: 7,
                child: Container(
                  width: 4,
                  height: (h * progress).clamp(0.0, h),
                  decoration: BoxDecoration(color: accent.withValues(alpha: 0.5), borderRadius: BorderRadius.circular(2)),
                ),
              ),
              Positioned(
                top: 16 + (h - thumb) * progress,
                left: 3,
                child: Container(
                  width: 12,
                  height: thumb,
                  decoration: BoxDecoration(color: accent, borderRadius: BorderRadius.circular(6)),
                ),
              ),
            ]),
          ),
        ),
      );
    });
  }
}

class _ReaderSettings extends StatelessWidget {
  const _ReaderSettings({required this.palette, this.onClose, this.compact = false});
  final ReaderPalette palette;
  final VoidCallback? onClose;
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final p = palette;
    final accent = Theme.of(context).colorScheme.primary;
    Widget label(String s) => Padding(
          padding: const EdgeInsets.only(top: 18, bottom: 8),
          child: Text(s.toUpperCase(), style: TextStyle(fontSize: 11, letterSpacing: 1.1, fontWeight: FontWeight.w600, color: p.muted)),
        );
    return Obx(() => SingleChildScrollView(
          padding: EdgeInsets.fromLTRB(20, compact ? 0 : 16, 20, 24),
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisSize: MainAxisSize.min, children: [
            if (!compact)
              Row(children: [
                Expanded(child: Text('Reading settings', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: p.text))),
                IconButton(icon: Icon(Icons.close, color: p.text, size: 20), onPressed: onClose),
              ]),
            label('Theme'),
            Row(children: [
              for (final t in ReaderTheme.values)
                Expanded(
                  child: Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: InkWell(
                      borderRadius: BorderRadius.circular(10),
                      onTap: () => uiController.readerTheme = t,
                      child: Container(
                        height: 52,
                        alignment: Alignment.center,
                        decoration: BoxDecoration(
                          color: ReaderPalette.of(t).background,
                          borderRadius: BorderRadius.circular(10),
                          border: Border.all(color: uiController.readerTheme == t ? accent : p.line, width: uiController.readerTheme == t ? 2 : 1),
                        ),
                        child: Text(ReaderPalette.label(t), style: TextStyle(fontSize: 12, color: ReaderPalette.of(t).text)),
                      ),
                    ),
                  ),
                ),
            ]),
            label('Font'),
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(value: true, label: Text('Serif')),
                ButtonSegment(value: false, label: Text('Sans')),
              ],
              selected: {uiController.readerSerif},
              onSelectionChanged: (s) => uiController.readerSerif = s.first,
            ),
            label('Text size · ${uiController.fontSize.round()}'),
            Row(children: [
              Text('A', style: TextStyle(fontSize: 13, color: p.muted)),
              Expanded(
                child: Slider(min: 12, max: 30, divisions: 18, value: uiController.fontSize.clamp(12, 30), onChanged: (v) => uiController.fontSize = v),
              ),
              Text('A', style: TextStyle(fontSize: 22, color: p.text)),
            ]),
            label('Line spacing · ${uiController.lineHeight.toStringAsFixed(1)}'),
            Slider(min: 1.2, max: 2.4, divisions: 12, value: uiController.lineHeight.clamp(1.2, 2.4), onChanged: (v) => uiController.lineHeight = v),
            if (!compact) ...[
              label('Column width · ${uiController.readerColumnWidth.round()}px'),
              Slider(
                min: 520,
                max: 960,
                divisions: 11,
                value: uiController.readerColumnWidth.clamp(520, 960),
                onChanged: (v) => uiController.readerColumnWidth = v,
              ),
            ],
            const SizedBox(height: 8),
            SwitchListTile(
              contentPadding: EdgeInsets.zero,
              title: Text('Justify text', style: TextStyle(color: p.text)),
              value: uiController.readerJustify,
              onChanged: (v) => uiController.readerJustify = v,
            ),
            if (offlineSupported)
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: Text('Volume keys turn pages', style: TextStyle(color: p.text)),
                value: uiController.volumeKeyPaging,
                onChanged: (v) => uiController.volumeKeyPaging = v,
              ),
            if (!compact) ...[
              label('Shortcuts'),
              Text('← → chapters · Space page down · T theme · Esc close', style: TextStyle(fontSize: 12, color: p.muted, height: 1.6)),
            ],
          ]),
        ));
  }
}
