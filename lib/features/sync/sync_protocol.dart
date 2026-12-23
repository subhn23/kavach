import 'dart:convert';
import 'dart:typed_data';

import '../vault/data/vault_repository.dart';
import '../vault/domain/vault_entry.dart';
import 'handshake.dart';
import 'merge.dart';

class SyncOutcome {
  const SyncOutcome({
    required this.peerName,
    required this.changed,
    required this.overwritten,
    required this.entryCount,
  });
  final String peerName;

  /// Whether this device's vault changed.
  final bool changed;

  /// Titles of local entries that were replaced by a newer or deleted remote
  /// version.
  final List<String> overwritten;
  final int entryCount;
}

/// Runs symmetrically on both devices over an established [SecureSession]:
/// each sends its whole state, merges what it receives and saves. Vaults are
/// small (kilobytes to a few megabytes), so sending everything keeps the
/// protocol simple and always correct, and both sides converge in one round.
abstract final class SyncProtocol {
  static Future<SyncOutcome> run(
    SecureSession s,
    VaultRepository repo, {
    DateTime Function()? clock,
  }) async {
    final now = (clock ?? () => DateTime.now().toUtc())();
    final local = SyncState(entries: repo.entries, tombstones: repo.tombstones);
    await s.send(_encode(local));
    final remote = _decode(
      await s.receive(timeout: const Duration(minutes: 2)),
    );
    final r = SyncMerge.merge(local, remote, now: now);
    if (r.changedLocal) {
      await repo.replaceAll(r.merged.entries, r.merged.tombstones);
    }
    final titles = {for (final e in local.entries) e.id: e.title};
    // Tell the peer we are done before closing, so it never sees a cut-off.
    await s.send(Uint8List.fromList(utf8.encode('{"type":"done"}')));
    try {
      await s.receive(timeout: const Duration(seconds: 30));
    } catch (_) {}
    return SyncOutcome(
      peerName: s.peer.name,
      changed: r.changedLocal,
      overwritten: [for (final id in r.overwritten) titles[id] ?? id],
      entryCount: r.merged.entries.length,
    );
  }

  static Uint8List _encode(SyncState s) => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'type': 'state',
        'v': 1,
        'entries': [for (final e in s.entries) e.toJson()],
        'tombstones': {
          for (final t in s.tombstones.entries)
            t.key: t.value.toUtc().toIso8601String(),
        },
      }),
    ),
  );

  static SyncState _decode(Uint8List b) {
    final m = jsonDecode(utf8.decode(b)) as Map<String, dynamic>;
    if (m['type'] != 'state') {
      throw const FormatException('Unexpected sync message');
    }
    return SyncState(
      entries: [
        for (final e in m['entries'] as List)
          VaultEntry.fromJson(e as Map<String, dynamic>),
      ],
      tombstones: {
        for (final t in ((m['tombstones'] as Map?) ?? const {}).entries)
          t.key as String: DateTime.parse(t.value as String),
      },
    );
  }
}
