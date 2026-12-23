import '../vault/domain/vault_entry.dart';

/// The syncable content of a vault.
class SyncState {
  const SyncState({required this.entries, required this.tombstones});
  final List<VaultEntry> entries;

  /// Entry id -> when it was deleted.
  final Map<String, DateTime> tombstones;
}

class MergeResult {
  const MergeResult({
    required this.merged,
    required this.changedLocal,
    required this.overwritten,
  });

  final SyncState merged;

  /// True if [merged] differs from the local side.
  final bool changedLocal;

  /// Ids where the local version was replaced by a different remote one
  /// (a real conflict resolved by "newest wins"); the UI tells the user.
  final List<String> overwritten;
}

/// Item-level, last-writer-wins merge with tombstones.
///
/// Properties (tested): commutative, associative and idempotent, so devices
/// converge no matter the order or number of syncs. It does not try to merge
/// two edits of the same entry field by field; the newer whole entry wins and
/// the replaced local one is reported in [MergeResult.overwritten].
abstract final class SyncMerge {
  static MergeResult merge(
    SyncState local,
    SyncState remote, {
    DateTime? now,
    Duration tombstoneRetention = const Duration(days: 180),
  }) {
    final le = {for (final e in local.entries) e.id: e};
    final re = {for (final e in remote.entries) e.id: e};
    final ids = {
      ...le.keys,
      ...re.keys,
      ...local.tombstones.keys,
      ...remote.tombstones.keys,
    };
    final entries = <VaultEntry>[];
    final tombs = <String, DateTime>{};
    final overwritten = <String>[];

    for (final id in ids) {
      final entry = _newest(le[id], re[id]);
      final tomb = _later(local.tombstones[id], remote.tombstones[id]);
      if (entry != null && (tomb == null || entry.updatedAt.isAfter(tomb))) {
        entries.add(entry);
        if (le[id] != null &&
            re[id] != null &&
            identical(entry, re[id]) &&
            le[id] != re[id]) {
          overwritten.add(id);
        }
      } else if (tomb != null) {
        tombs[id] = tomb;
        if (le[id] != null) overwritten.add(id);
      }
    }

    if (now != null) {
      final cutoff = now.subtract(tombstoneRetention);
      tombs.removeWhere((_, at) => at.isBefore(cutoff));
    }

    final merged = SyncState(entries: entries, tombstones: tombs);
    return MergeResult(
      merged: merged,
      changedLocal: !_same(local, merged),
      overwritten: overwritten..sort(),
    );
  }

  static VaultEntry? _newest(VaultEntry? a, VaultEntry? b) {
    if (a == null) return b;
    if (b == null) return a;
    final c = a.updatedAt.compareTo(b.updatedAt);
    if (c != 0) return c > 0 ? a : b;
    if (a == b) return a;
    // Same instant, different content: pick the same one on every device.
    return a.toJson().toString().compareTo(b.toJson().toString()) >= 0 ? a : b;
  }

  static DateTime? _later(DateTime? a, DateTime? b) {
    if (a == null) return b;
    if (b == null) return a;
    return a.isAfter(b) ? a : b;
  }

  static bool _same(SyncState a, SyncState b) {
    if (a.entries.length != b.entries.length ||
        a.tombstones.length != b.tombstones.length) {
      return false;
    }
    final ae = {for (final e in a.entries) e.id: e};
    for (final e in b.entries) {
      if (ae[e.id] != e) return false;
    }
    for (final k in b.tombstones.entries) {
      if (a.tombstones[k.key] != k.value) return false;
    }
    return true;
  }
}
