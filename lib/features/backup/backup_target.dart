import 'dart:io';
import 'dart:typed_data';

class BackupInfo {
  const BackupInfo({
    required this.id,
    required this.name,
    required this.createdAt,
    required this.size,
  });
  final String id;
  final String name;
  final DateTime createdAt;
  final int size;
}

sealed class BackupException implements Exception {
  const BackupException(this.message);
  final String message;
  @override
  String toString() => message;
}

class BackupOffline extends BackupException {
  const BackupOffline()
    : super('No connection to the backup location. Try again when online.');
}

class BackupAuthRevoked extends BackupException {
  const BackupAuthRevoked()
    : super('Access to the backup account was removed. Sign in again.');
}

class BackupQuotaExceeded extends BackupException {
  const BackupQuotaExceeded()
    : super('The backup location is full. Free up space or keep fewer copies.');
}

class BackupUnavailable extends BackupException {
  const BackupUnavailable(super.message);
}

/// Somewhere to keep copies of the (already encrypted) vault file.
abstract interface class BackupTarget {
  String get label;
  Future<List<BackupInfo>> list();
  Future<void> upload(String name, Uint8List bytes);
  Future<Uint8List> download(String id);
  Future<void> delete(String id);
}

/// A folder on disk. Point it at a folder that Google Drive, iCloud Drive,
/// OneDrive, Syncthing or a USB stick keeps, and the copies travel with it.
class FolderBackupTarget implements BackupTarget {
  FolderBackupTarget(this.directory);
  final Directory directory;

  static final _name = RegExp(r'^kavach-\d{8}-\d{6}\.kvch$');

  @override
  String get label => directory.path;

  @override
  Future<List<BackupInfo>> list() async {
    if (!await directory.exists()) {
      throw const BackupUnavailable('The backup folder no longer exists.');
    }
    final out = <BackupInfo>[];
    await for (final f in directory.list()) {
      if (f is! File) continue;
      final name = f.uri.pathSegments.last;
      if (!_name.hasMatch(name)) continue;
      final st = await f.stat();
      out.add(
        BackupInfo(
          id: f.path,
          name: name,
          createdAt: BackupNames.parse(name) ?? st.modified.toUtc(),
          size: st.size,
        ),
      );
    }
    return out..sort((a, b) => b.createdAt.compareTo(a.createdAt));
  }

  @override
  Future<void> upload(String name, Uint8List bytes) async {
    if (!await directory.exists()) {
      throw const BackupUnavailable('The backup folder no longer exists.');
    }
    final tmp = File('${directory.path}/.$name.tmp');
    try {
      await tmp.writeAsBytes(bytes, flush: true);
      await tmp.rename('${directory.path}/$name');
    } on FileSystemException catch (e) {
      if (await tmp.exists()) await tmp.delete();
      if (e.osError?.errorCode == 28) throw const BackupQuotaExceeded();
      throw BackupUnavailable('Could not write the backup: ${e.message}');
    }
  }

  @override
  Future<Uint8List> download(String id) => File(id).readAsBytes();

  @override
  Future<void> delete(String id) async {
    final f = File(id);
    if (await f.exists()) await f.delete();
  }
}

abstract final class BackupNames {
  static String two(int n) => n.toString().padLeft(2, '0');

  static String forTime(DateTime t) {
    final u = t.toUtc();
    return 'kavach-${u.year}${two(u.month)}${two(u.day)}-'
        '${two(u.hour)}${two(u.minute)}${two(u.second)}.kvch';
  }

  static DateTime? parse(String name) {
    final m = RegExp(
      r'^kavach-(\d{4})(\d{2})(\d{2})-(\d{2})(\d{2})(\d{2})\.kvch$',
    ).firstMatch(name);
    if (m == null) return null;
    final v = [for (var i = 1; i <= 6; i++) int.parse(m.group(i)!)];
    return DateTime.utc(v[0], v[1], v[2], v[3], v[4], v[5]);
  }
}
