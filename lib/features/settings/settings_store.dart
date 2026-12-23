import 'dart:io';

abstract interface class SettingsStore {
  Future<String?> read();
  Future<void> write(String json);
}

class FileSettingsStore implements SettingsStore {
  FileSettingsStore(this.file);
  final File file;

  @override
  Future<String?> read() async =>
      await file.exists() ? file.readAsString() : null;

  @override
  Future<void> write(String json) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsString(json, flush: true);
    await tmp.rename(file.path);
  }
}

class InMemorySettingsStore implements SettingsStore {
  String? raw;
  bool failWrites = false;

  @override
  Future<String?> read() async => raw;

  @override
  Future<void> write(String json) async {
    if (failWrites) throw const FileSystemException('simulated');
    raw = json;
  }
}
