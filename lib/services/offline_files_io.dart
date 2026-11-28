import 'dart:io';

import 'package:path_provider/path_provider.dart';

/// Chapter files under the app's private documents folder.
class OfflineFiles {
  Directory? _dir;

  Future<Directory> _root() async {
    if (_dir != null) return _dir!;
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/offline_chapters');
    if (!await dir.exists()) await dir.create(recursive: true);
    return _dir = dir;
  }

  Future<String?> readIndex() => read('_index.json');
  Future<void> writeIndex(String data) => write('_index.json', data);

  Future<void> write(String name, String data) async {
    final dir = await _root();
    await File('${dir.path}/$name').writeAsString(data, flush: true);
  }

  Future<String?> read(String name) async {
    final dir = await _root();
    final f = File('${dir.path}/$name');
    if (!await f.exists()) return null;
    return f.readAsString();
  }

  Future<void> delete(String name) async {
    final dir = await _root();
    final f = File('${dir.path}/$name');
    if (await f.exists()) await f.delete();
  }

  Future<void> clear() async {
    final dir = await _root();
    if (await dir.exists()) await dir.delete(recursive: true);
    _dir = null;
  }
}
