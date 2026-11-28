/// No-op storage used on web, where offline downloads aren't offered.
class OfflineFiles {
  Future<String?> readIndex() async => null;
  Future<void> writeIndex(String data) async {}
  Future<void> write(String name, String data) async {}
  Future<String?> read(String name) async => null;
  Future<void> delete(String name) async {}
  Future<void> clear() async {}
}
