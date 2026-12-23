import 'dart:async';
import 'dart:collection';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:cryptography/cryptography.dart';
import 'package:flutter/foundation.dart';

import '../vault/data/vault_repository.dart';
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

/// Website icons for the unlocked vault. Off until the user turns it on. The
/// cache is encrypted with a key kept inside the vault, because a list of
/// icons is a list of the sites someone uses.
class SiteIcons extends ChangeNotifier {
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

  static const _retry = Duration(days: 7);
  static const _parallel = 4;
  static final _aead = Xchacha20.poly1305Aead();

  final _icons = <String, Uint8List>{};
  final _missing = <String, DateTime>{};
  final _queue = Queue<String>();
  final _pending = <String>{};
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
      _missing.clear();
      _queue.clear();
      _pending.clear();
      await _store.delete();
    }
    _changed();
  }

  /// The icon if it is here; otherwise null, and it is fetched in the
  /// background and listeners are told.
  Uint8List? iconFor(String host) {
    if (!_enabled || _disposed) return null;
    final icon = _icons[host];
    if (icon != null) return icon;
    final failed = _missing[host];
    if (failed != null && _clock().difference(failed) < _retry) return null;
    if (_pending.add(host)) {
      _queue.add(host);
      _pump();
    }
    return null;
  }

  Future<void> _pump() async {
    await _loading;
    while (_running < _parallel && _queue.isNotEmpty) {
      final host = _queue.removeFirst();
      if (_icons.containsKey(host)) {
        _pending.remove(host);
        _changed();
        continue;
      }
      _running++;
      unawaited(_fetch(host));
    }
  }

  Future<void> _fetch(String host) async {
    final icon = await _fetcher!.fetch(host);
    _running--;
    _pending.remove(host);
    if (!_enabled || _disposed) return;
    if (icon == null) {
      _missing[host] = _clock();
    } else {
      _icons[host] = icon;
      _missing.remove(host);
      _changed();
    }
    // One write per batch, not per icon.
    if (_running == 0 && _queue.isEmpty) await _save();
    await _pump();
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
      (json['missing'] as Map<String, dynamic>).forEach(
        (h, v) => _missing[h] = DateTime.parse(v as String),
      );
    } catch (_) {
      // A damaged or foreign cache is simply rebuilt.
    }
  }

  Future<void> _save() async {
    try {
      final key = await _secretKey();
      if (key == null || !_enabled) return;
      final box = await _aead.encrypt(
        utf8.encode(
          jsonEncode({
            'icons': {
              for (final e in _icons.entries) e.key: base64Encode(e.value),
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
