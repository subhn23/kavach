import 'dart:io';
import 'dart:typed_data';

/// Where the encrypted bytes live. Knows nothing about crypto.
abstract interface class VaultStore {
  Future<bool> exists();
  Future<Uint8List?> read();
  Future<Uint8List?> readBackup();
  Future<void> write(Uint8List bytes);
}

/// Crash-safe file storage: write to `.tmp`, flush to disk, keep the previous
/// version as `.bak`, then atomically rename over the target.
class FileVaultStore implements VaultStore {
  FileVaultStore(this.file);
  final File file;

  File get _tmp => File('${file.path}.tmp');
  File get _bak => File('${file.path}.bak');

  @override
  Future<bool> exists() => file.exists();

  @override
  Future<Uint8List?> read() async =>
      await file.exists() ? await file.readAsBytes() : null;

  @override
  Future<Uint8List?> readBackup() async =>
      await _bak.exists() ? await _bak.readAsBytes() : null;

  @override
  Future<void> write(Uint8List bytes) async {
    await file.parent.create(recursive: true);
    await _tmp.writeAsBytes(bytes, flush: true);
    if (await file.exists()) await file.copy(_bak.path);
    await _tmp.rename(file.path);
  }
}

/// For tests.
class InMemoryVaultStore implements VaultStore {
  Uint8List? bytes;
  Uint8List? backup;
  bool failNextWrite = false;

  @override
  Future<bool> exists() async => bytes != null;

  @override
  Future<Uint8List?> read() async => bytes;

  @override
  Future<Uint8List?> readBackup() async => backup;

  @override
  Future<void> write(Uint8List data) async {
    if (failNextWrite) {
      failNextWrite = false;
      throw const FileSystemException('simulated write failure');
    }
    backup = bytes;
    bytes = Uint8List.fromList(data);
  }
}
