import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/services/offline_store.dart';
import 'package:light_novel_reader_client/ui/layout.dart';

/// Per-chapter download toggle (Android only; renders nothing elsewhere).
class DownloadChapterButton extends StatelessWidget {
  const DownloadChapterButton({super.key, required this.chapter});
  final ChapterListItem chapter;

  @override
  Widget build(BuildContext context) {
    final store = OfflineStore.instance;
    if (!store.supported) return const SizedBox.shrink();
    return Obx(() {
      if (store.isDownloading(chapter.source, chapter.url)) {
        return const SizedBox(width: 44, height: 44, child: Padding(padding: EdgeInsets.all(14), child: CircularProgressIndicator(strokeWidth: 2)));
      }
      final done = store.isDownloaded(chapter.source, chapter.url);
      return IconButton(
        tooltip: done ? 'Remove download' : 'Download for offline',
        icon: Icon(done ? Icons.download_done_rounded : Icons.download_rounded,
            size: 20, color: done ? const Color(0xFF3FB68B) : context.colors.onSurfaceVariant),
        onPressed: () => done ? store.remove(chapter.source, chapter.url) : store.download(chapter),
      );
    });
  }
}
