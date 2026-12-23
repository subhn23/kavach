import '../vault/data/vault_repository.dart';
import 'backup_target.dart';

/// Copies the encrypted vault file to a [BackupTarget], keeps the newest
/// [keep] copies, and restores one on request. The file is encrypted before
/// it leaves the device (it is the vault file itself), so the backup location
/// never sees anything readable.
class BackupService {
  BackupService(
    this._repo,
    this.target, {
    this.keep = 10,
    DateTime Function()? clock,
  }) : _clock = clock ?? (() => DateTime.now().toUtc());

  final VaultRepository _repo;
  final BackupTarget target;
  final int keep;
  final DateTime Function() _clock;

  Future<BackupInfo> backupNow() async {
    final bytes = await _repo.encryptedBytes();
    if (bytes == null) {
      throw const BackupUnavailable('There is no vault to back up yet.');
    }
    final now = _clock();
    final name = BackupNames.forTime(now);
    await target.upload(name, bytes);
    await prune();
    return BackupInfo(id: name, name: name, createdAt: now, size: bytes.length);
  }

  /// Deletes all but the newest [keep] copies. Never deletes the last one.
  Future<int> prune() async {
    final all = await target.list();
    if (all.length <= keep || keep < 1) return 0;
    final old = all.sublist(keep);
    for (final b in old) {
      await target.delete(b.id);
    }
    return old.length;
  }

  Future<List<BackupInfo>> versions() => target.list();

  /// Whether an automatic backup is due, given the newest copy.
  static bool isDue({
    required DateTime? last,
    required int everyDays,
    required DateTime now,
  }) {
    if (everyDays <= 0) return false;
    if (last == null) return true;
    return now.difference(last) >= Duration(days: everyDays);
  }

  /// Backs up if due. Errors are returned, not thrown: automatic backups must
  /// never get in the way of using the vault.
  Future<BackupException?> runIfDue(int everyDays) async {
    try {
      final list = await target.list();
      final last = list.isEmpty ? null : list.first.createdAt;
      if (!isDue(last: last, everyDays: everyDays, now: _clock())) return null;
      await backupNow();
      return null;
    } on BackupException catch (e) {
      return e;
    } catch (e) {
      return BackupUnavailable('Backup failed: $e');
    }
  }

  /// Replaces the vault with [b] after checking [password] opens it. The
  /// vault is then locked; unlock with that same password.
  Future<void> restore(BackupInfo b, String password) async {
    final bytes = await target.download(b.id);
    await _repo.restoreEncrypted(bytes, password);
  }
}
