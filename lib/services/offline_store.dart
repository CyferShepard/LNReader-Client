import 'dart:convert';

import 'package:get/get.dart';
import 'package:light_novel_reader_client/globals.dart';
import 'package:light_novel_reader_client/models/chapter.dart';
import 'package:light_novel_reader_client/models/chapters.dart';
import 'package:light_novel_reader_client/services/offline_files_stub.dart'
    if (dart.library.io) 'package:light_novel_reader_client/services/offline_files_io.dart';
import 'package:universal_platform/universal_platform.dart';

/// Chapters saved on the device for reading without a connection.
///
/// Android only: on web and desktop every method is a no-op, and nothing in
/// the UI offers downloads there.
class OfflineStore extends GetxController {
  static OfflineStore get instance => Get.put(OfflineStore());

  bool get supported => UniversalPlatform.isAndroid;

  final _downloaded = <String>{}.obs;
  final _inProgress = <String>{}.obs;
  final _queued = 0.obs;
  int get queued => _queued.value;

  final OfflineFiles _files = OfflineFiles();
  bool _ready = false;

  static String key(String source, String url) => '$source|$url';

  bool isDownloaded(String source, String url) => _downloaded.contains(key(source, url));
  bool isDownloading(String source, String url) => _inProgress.contains(key(source, url));
  int get downloadedCount => _downloaded.length;

  Future<void> init() async {
    if (!supported || _ready) return;
    _ready = true;
    final index = await _files.readIndex();
    if (index != null) {
      _downloaded.addAll((jsonDecode(index) as List).map((e) => e.toString()));
    }
  }

  Future<void> _saveIndex() => _files.writeIndex(jsonEncode(_downloaded.toList()));

  Future<bool> download(ChapterListItem chapter) async {
    if (!supported) return false;
    await init();
    final k = key(chapter.source, chapter.url);
    if (_downloaded.contains(k) || _inProgress.contains(k)) return true;
    _inProgress.add(k);
    try {
      final data = await client.getChapter(chapter.url, chapter.source, chapter.additionalProps);
      await _files.write(_fileName(k), jsonEncode(data.toJson()));
      _downloaded.add(k);
      await _saveIndex();
      return true;
    } catch (e) {
      logger.error('Offline download failed for ${chapter.url}: $e');
      return false;
    } finally {
      _inProgress.remove(k);
    }
  }

  /// Downloads chapters one after another so the server isn't flooded.
  Future<int> downloadMany(List<ChapterListItem> chapters) async {
    var ok = 0;
    _queued.value += chapters.length;
    for (final c in chapters) {
      if (await download(c)) ok++;
      _queued.value = (_queued.value - 1).clamp(0, 1 << 30);
    }
    return ok;
  }

  Future<Chapter?> load(String source, String url) async {
    if (!supported) return null;
    await init();
    final k = key(source, url);
    if (!_downloaded.contains(k)) return null;
    final raw = await _files.read(_fileName(k));
    if (raw == null) {
      _downloaded.remove(k);
      await _saveIndex();
      return null;
    }
    return Chapter.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  }

  Future<void> remove(String source, String url) async {
    if (!supported) return;
    final k = key(source, url);
    await _files.delete(_fileName(k));
    _downloaded.remove(k);
    await _saveIndex();
  }

  Future<void> removeAllFor(String source, Iterable<String> urls) async {
    for (final u in urls) {
      final k = key(source, u);
      if (_downloaded.contains(k)) {
        await _files.delete(_fileName(k));
        _downloaded.remove(k);
      }
    }
    await _saveIndex();
  }

  Future<void> clear() async {
    if (!supported) return;
    await _files.clear();
    _downloaded.clear();
  }

  String _fileName(String k) => '${base64Url.encode(utf8.encode(k)).replaceAll('=', '')}.json';
}
