import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../vault/data/vault_repository.dart';
import '../vault/domain/vault_entry.dart';
import '../vault/domain/vault_groups.dart';
import 'icon_fetcher.dart';

/// Where the encrypted icon cache is kept.
abstract interface class IconStore {
  Future<Uint8List?> read();
  Future<void> write(Uint8List bytes);
  Future<void> delete();
}

class InMemoryIconStore implements IconStore {
  Uint8List? data;
  @override
  Future<Uint8List?> read() async => data;
  @override
  Future<void> write(Uint8List bytes) async => data = bytes;
  @override
  Future<void> delete() async => data = null;
}

class FileIconStore implements IconStore {
  FileIconStore(this.file);
  final File file;

  @override
  Future<Uint8List?> read() async =>
      await file.exists() ? file.readAsBytes() : null;

  @override
  Future<void> write(Uint8List bytes) async {
    final tmp = File('${file.path}.tmp');
    await tmp.writeAsBytes(bytes, flush: true);
    await tmp.rename(file.path);
  }

  @override
  Future<void> delete() async {
    if (await file.exists()) await file.delete();
  }
}

/// Icons passed between paired devices during sync.
abstract interface class IconShare {
  Map<String, Uint8List> export();
  Future<void> import(Map<String, Uint8List> icons);
}

/// Website icons for the unlocked vault. Off until the user turns it on. The
/// cache is encrypted with a key kept inside the vault, because a list of
/// icons is a list of the sites someone uses.
class SiteIcons extends ChangeNotifier implements IconShare {
  SiteIcons({
    required this._repo,
    required this._store,
    required this._fetcher,
    DateTime Function()? clock,
  }) : _clock = clock ?? DateTime.now;

  final VaultRepository _repo;
  final IconStore _store;
  final IconFetcher? _fetcher;
  final DateTime Function() _clock;

  /// A site that could not be reached is tried again after this long; an icon
  /// we have is refreshed after [_refresh]. It is kept if the refresh fails.
  static const _retry = Duration(hours: 1);
  static const _refresh = Duration(days: 7);
  static const _maxShared = 8 * 1024 * 1024;
  static const _parallel = 4;
  static final _aead = Xchacha20.poly1305Aead();

  final _icons = <String, Uint8List>{};
  final _fetched = <String, DateTime>{};
  final _missing = <String, DateTime>{};
  var _unsaved = 0;
  final _queue = Queue<String>();
  final _pending = <String>{};

  /// Sites to fetch again however recent their icon is.
  final _forced = <String>{};
  var _running = 0;
  var _enabled = false;
  var _disposed = false;
  SecretKey? _key;
  Future<void>? _loading;

  bool get enabled => _enabled;

  Future<void> setEnabled(bool on) async {
    if (on == _enabled || _fetcher == null) return;
    _enabled = on;
    if (on) {
      await (_loading = _load());
    } else {
      _icons.clear();
      _fetched.clear();
      _missing.clear();
      _queue.clear();
      _pending.clear();
      _forced.clear();
      await _store.delete();
    }
    _changed();
  }

  /// The icon if it is here. Missing or old ones are fetched in the
  /// background and listeners are told.
  Uint8List? iconFor(String host) {
    if (!_enabled || _disposed) return null;
    _want(host);
    return _icons[host];
  }

  /// Every site the vault list shows: each entry's host and the main domain
  /// of grouped ones.
  static Set<String> hostsOf(Iterable<VaultEntry> entries) => {
    for (final e in entries) ?VaultGroups.hostOf(e),
    for (final row in VaultGroups.of(entries.toList()))
      if (row is DomainRow && !row.isSubnet) row.domain,
  };

  /// Fetches icons for all [entries], not only the ones on screen.
  Future<void> track(Iterable<VaultEntry> entries) async {
    if (!_enabled || _disposed) return;
    final hosts = hostsOf(entries);
    await _loading;
    if (!_enabled || _disposed) return;
    hosts.forEach(_want);
  }

  /// Fetches every icon for [entries] again, for a site that has changed its
  /// icon. An icon is only replaced once its new one arrives.
  Future<void> refresh(Iterable<VaultEntry> entries) async {
    if (!_enabled || _disposed) return;
    final hosts = hostsOf(entries);
    await _loading;
    if (!_enabled || _disposed) return;
    for (final host in hosts) {
      _forced.add(host);
      _missing.remove(host);
      _enqueue(host);
    }
  }

  void _want(String host) {
    final now = _clock();
    bool within(DateTime? t, Duration d) => t != null && now.difference(t) < d;
    if (_icons.containsKey(host) && within(_fetched[host], _refresh)) return;
    if (within(_missing[host], _retry)) return;
    _enqueue(host);
  }

  void _enqueue(String host) {
    if (_pending.add(host)) {
      _queue.add(host);
      _pump();
    }
  }

  Future<void> _pump() async {
    await _loading;
    while (_running < _parallel && _queue.isNotEmpty) {
      _running++;
      unawaited(_fetch(_queue.removeFirst()));
    }
  }

  Future<void> _fetch(String host) async {
    // Loading the cache may have supplied it in the meantime.
    final cached = _fetched[host];
    final fresh =
        !_forced.remove(host) &&
        _icons.containsKey(host) &&
        cached != null &&
        _clock().difference(cached) < _refresh;
    final icon = fresh ? null : await _fetcher!.fetch(host);
    _running--;
    _pending.remove(host);
    if (!_enabled || _disposed) return;
    if (icon != null) {
      _icons[host] = icon;
      _fetched[host] = _clock();
      _missing.remove(host);
      _changed();
    } else if (!fresh) {
      _missing[host] = _clock(); // any icon we already have stays
    }
    // Written in batches, not once per icon.
    if (++_unsaved >= 20 || (_running == 0 && _queue.isEmpty)) await _save();
    await _pump();
  }

  @override
  Map<String, Uint8List> export() {
    if (!_enabled) return const {};
    var total = 0;
    return {
      for (final e in _icons.entries)
        if ((total += e.value.length) <= _maxShared) e.key: e.value,
    };
  }

  /// Takes icons this device lacks, only for sites in its own vault.
  @override
  Future<void> import(Map<String, Uint8List> icons) async {
    if (!_enabled || _disposed || !_repo.isUnlocked) return;
    await _loading;
    if (!_repo.isUnlocked) return;
    final mine = hostsOf(_repo.entries);
    var added = false;
    for (final e in icons.entries) {
      if (!mine.contains(e.key) || _icons.containsKey(e.key)) continue;
      if (e.value.length > IconFetcher.maxIcon ||
          !IconFetcher.isImage(e.value)) {
        continue;
      }
      _icons[e.key] = e.value;
      _fetched[e.key] = _clock();
      _missing.remove(e.key);
      added = true;
    }
    if (!added) return;
    await _save();
    _changed();
  }

  Future<SecretKey?> _secretKey() async {
    if (_key != null) return _key;
    if (!_repo.isUnlocked) return null;
    var text = _repo.meta['iconKey'] as String?;
    if (text == null) {
      final r = Random.secure();
      text = base64Encode(List.generate(32, (_) => r.nextInt(256)));
      await _repo.setMeta('iconKey', text);
    }
    return _key = SecretKey(base64Decode(text));
  }

  Future<void> _load() async {
    try {
      final key = await _secretKey();
      final bytes = await _store.read();
      if (key == null || bytes == null) return;
      final clear = await _aead.decrypt(
        SecretBox.fromConcatenation(bytes, nonceLength: 24, macLength: 16),
        secretKey: key,
      );
      final json = jsonDecode(utf8.decode(clear)) as Map<String, dynamic>;
      (json['icons'] as Map<String, dynamic>).forEach(
        (h, v) => _icons[h] = base64Decode(v as String),
      );
      ((json['fetched'] as Map<String, dynamic>?) ?? const {}).forEach(
        (h, v) => _fetched[h] = DateTime.parse(v as String),
      );
      (json['missing'] as Map<String, dynamic>).forEach(
        (h, v) => _missing[h] = DateTime.parse(v as String),
      );
    } catch (_) {
      // A damaged or foreign cache is simply rebuilt.
    }
  }

  Future<void> _save() async {
    try {
      _unsaved = 0;
      final key = await _secretKey();
      if (key == null || !_enabled) return;
      final box = await _aead.encrypt(
        utf8.encode(
          jsonEncode({
            'icons': {
              for (final e in _icons.entries) e.key: base64Encode(e.value),
            },
            'fetched': {
              for (final e in _fetched.entries)
                e.key: e.value.toIso8601String(),
            },
            'missing': {
              for (final e in _missing.entries)
                e.key: e.value.toIso8601String(),
            },
          }),
        ),
        secretKey: key,
      );
      await _store.write(Uint8List.fromList(box.concatenation()));
    } catch (_) {
      // Only a cache.
    }
  }

  void _changed() {
    if (!_disposed) notifyListeners();
  }

  @override
  void dispose() {
    _disposed = true;
    _icons.clear();
    super.dispose();
  }
}
