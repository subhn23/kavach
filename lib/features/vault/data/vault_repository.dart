import 'dart:convert';
import 'dart:typed_data';

import 'package:unorm_dart/unorm_dart.dart' as unorm;

import '../../../core/crypto/errors.dart';
import '../../../core/crypto/vault_crypto.dart';
import '../domain/vault_entry.dart';
import 'schema_migrator.dart';
import 'vault_store.dart';

/// Owns the unlocked vault in memory and persists every change encrypted.
class VaultRepository {
  VaultRepository({required this._store, required this._crypto});

  final VaultStore _store;
  final VaultCrypto _crypto;

  static const _schema = 1;
  static const _migrator = SchemaMigrator.kavach;

  /// NFKC, so the same password typed on different platforms or keyboards
  /// (composed vs. decomposed accents, full-width letters) opens the vault.
  static String _norm(String p) => unorm.nfkc(p);

  DerivedKey? _key;
  List<VaultEntry> _entries = const [];
  Map<String, DateTime> _tombstones = const {};
  Map<String, dynamic> _meta = const {};

  bool get isUnlocked => _key != null;
  Future<bool> exists() => _store.exists();

  List<VaultEntry> get entries {
    _requireUnlocked();
    return List.unmodifiable(_entries);
  }

  Future<void> create(String masterPassword) async {
    if (await _store.exists()) throw const VaultAlreadyExists();
    final key = await _crypto.deriveKey(_norm(masterPassword));
    await _store.write(await _crypto.encrypt(_encode(const []), key));
    _key = key;
    _entries = const [];
    _tombstones = const {};
    _meta = const {};
  }

  /// Small app data kept inside the encrypted vault (device identity, trusted
  /// devices). Locked away with everything else.
  Map<String, dynamic> get meta {
    _requireUnlocked();
    return Map.unmodifiable(_meta);
  }

  /// Sets [key] to [value] (JSON-compatible), or removes it when null.
  Future<void> setMeta(String key, Object? value) async {
    _requireUnlocked();
    final next = {..._meta};
    if (value == null) {
      next.remove(key);
    } else {
      next[key] = value;
    }
    await _persist(_entries, _tombstones, next);
  }

  Future<bool> hasBackup() async => (await _store.readBackup()) != null;

  Future<void> unlock(String masterPassword) async {
    final bytes = await _store.read();
    if (bytes == null) throw const VaultNotFound();
    await _open(bytes, masterPassword);
    await _upgradeKdfIfWeak(masterPassword);
  }

  /// Opens the previous version of the vault, for when the main file is
  /// damaged. On success the backup becomes the current vault again.
  Future<void> unlockFromBackup(String masterPassword) async {
    final bytes = await _store.readBackup();
    if (bytes == null) throw const VaultNotFound();
    await _open(bytes, masterPassword);
    await _store.write(bytes);
  }

  Future<void> _open(Uint8List bytes, String password) async {
    final normalised = _norm(password);
    ({Uint8List plaintext, DerivedKey key}) opened;
    try {
      opened = await _crypto.decrypt(bytes, normalised);
    } on WrongPasswordOrCorruptVault {
      // Vaults made before normalisation used the password as typed.
      if (normalised == password) rethrow;
      opened = await _crypto.decrypt(bytes, password);
    }
    try {
      final decoded = _decode(opened.plaintext);
      _entries = decoded.$1;
      _tombstones = decoded.$2;
      _meta = decoded.$3;
    } on VaultException {
      opened.key.destroy();
      rethrow;
    } catch (_) {
      opened.key.destroy();
      throw const InvalidVaultFormat('Vault contents are unreadable');
    }
    _key = opened.key;
  }

  /// Re-encrypts with today's KDF cost if the vault was made with less.
  /// Best effort: a failure here must never stop the user getting in.
  Future<void> _upgradeKdfIfWeak(String password) async {
    try {
      final bytes = await _store.read();
      if (bytes == null) return;
      final header = _crypto.readHeader(bytes);
      if (!header.params.isWeakerThan(_crypto.targetParams)) return;
      final newKey = await _crypto.deriveKey(_norm(password));
      await _store.write(
        await _crypto.encrypt(_encode(_entries, _tombstones), newKey),
      );
      _key?.destroy();
      _key = newKey;
    } catch (_) {
      // keep the already-open session on the old key
    }
  }

  void lock() {
    _key?.destroy();
    _key = null;
    _entries = const [];
    _tombstones = const {};
    _meta = const {};
  }

  /// Ids of deleted entries and when they were deleted. Kept so that a sync
  /// peer that still has the entry does not bring it back.
  Map<String, DateTime> get tombstones {
    _requireUnlocked();
    return Map.unmodifiable(_tombstones);
  }

  Future<void> upsert(VaultEntry entry) => upsertMany([entry]);

  /// Saves several entries with a single write (used by import and sync).
  Future<void> upsertMany(List<VaultEntry> entries) async {
    _requireUnlocked();
    final next = [..._entries];
    final tombs = {..._tombstones};
    for (final entry in entries) {
      final i = next.indexWhere((e) => e.id == entry.id);
      i < 0 ? next.add(entry) : next[i] = entry;
      tombs.remove(entry.id);
    }
    await _persist(next, tombs);
  }

  Future<void> delete(String id, {DateTime? at}) async {
    _requireUnlocked();
    if (!_entries.any((e) => e.id == id)) return;
    await _persist(_entries.where((e) => e.id != id).toList(), {
      ..._tombstones,
      id: at ?? DateTime.now().toUtc(),
    });
  }

  /// Replaces the whole content in one write. Used by sync and restore.
  Future<void> replaceAll(
    List<VaultEntry> entries,
    Map<String, DateTime> tombstones,
  ) async {
    _requireUnlocked();
    await _persist(List.of(entries), Map.of(tombstones));
  }

  /// The encrypted vault file exactly as stored, for backups. It is already
  /// protected by the master password, so a backup never holds plaintext.
  Future<Uint8List?> encryptedBytes() => _store.read();

  /// Whether [bytes] is a vault that [password] opens. Changes nothing.
  Future<bool> canOpen(Uint8List bytes, String password) async {
    try {
      await _open2(bytes, password);
      return true;
    } catch (_) {
      return false;
    }
  }

  /// Replaces the vault with a backup copy (the current file is kept as the
  /// local `.bak`) and locks, so the user unlocks the restored copy with its
  /// own password.
  Future<void> restoreEncrypted(Uint8List bytes, String password) async {
    if (!await canOpen(bytes, password)) {
      throw const WrongPasswordOrCorruptVault();
    }
    await _store.write(bytes);
    lock();
  }

  /// Checks a password against the stored vault without changing anything.
  Future<bool> verifyPassword(String password) async {
    final bytes = await _store.read();
    if (bytes == null) return false;
    try {
      await _open2(bytes, password);
      return true;
    } on WrongPasswordOrCorruptVault {
      return false;
    }
  }

  /// Verifies [current], then re-encrypts under a new salt and key.
  Future<void> changeMasterPassword({
    required String current,
    required String next,
  }) async {
    _requireUnlocked();
    final bytes = await _store.read();
    if (bytes == null) throw const VaultNotFound();
    await _open2(bytes, current); // throws if wrong
    final newKey = await _crypto.deriveKey(_norm(next));
    await _store.write(
      await _crypto.encrypt(_encode(_entries, _tombstones), newKey),
    );
    _key?.destroy();
    _key = newKey;
  }

  Future<void> _open2(Uint8List bytes, String password) async {
    try {
      (await _crypto.decrypt(bytes, _norm(password))).key.destroy();
    } on WrongPasswordOrCorruptVault {
      if (_norm(password) == password) rethrow;
      (await _crypto.decrypt(bytes, password)).key.destroy();
    }
  }

  /// Writes first, commits to memory only on success.
  Future<void> _persist(
    List<VaultEntry> next, [
    Map<String, DateTime>? tombs,
    Map<String, dynamic>? meta,
  ]) async {
    final t = tombs ?? _tombstones;
    final m = meta ?? _meta;
    await _store.write(await _crypto.encrypt(_encode(next, t, m), _key!));
    _entries = next;
    _tombstones = t;
    _meta = m;
  }

  void _requireUnlocked() {
    if (_key == null) throw const VaultLocked();
  }

  Uint8List _encode(
    List<VaultEntry> entries, [
    Map<String, DateTime> tombs = const {},
    Map<String, dynamic>? meta,
  ]) => Uint8List.fromList(
    utf8.encode(
      jsonEncode({
        'schema': _schema,
        'entries': entries.map((e) => e.toJson()).toList(),
        'tombstones': {
          for (final e in tombs.entries)
            e.key: e.value.toUtc().toIso8601String(),
        },
        if ((meta ?? _meta).isNotEmpty) 'meta': meta ?? _meta,
      }),
    ),
  );

  (List<VaultEntry>, Map<String, DateTime>, Map<String, dynamic>) _decode(
    Uint8List bytes,
  ) {
    final m = _migrator.migrate(
      jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>,
    );
    final tombs = (m['tombstones'] as Map?) ?? const {};
    return (
      [
        for (final e in m['entries'] as List)
          VaultEntry.fromJson(e as Map<String, dynamic>),
      ],
      {
        for (final e in tombs.entries)
          e.key as String: DateTime.parse(e.value as String),
      },
      Map<String, dynamic>.from((m['meta'] as Map?) ?? const {}),
    );
  }
}
