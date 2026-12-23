import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import '../features/transfer/chromium_import.dart';

/// A Chromium browser Kavach knows how to read on macOS.
class _MacBrowser {
  const _MacBrowser(this.id, this.label, this.dir, this.keychainService);

  final String id;
  final String label;

  /// Folder under ~/Library/Application Support.
  final String dir;

  /// The login-Keychain item that holds the Safe Storage password.
  final String keychainService;

  static const all = <_MacBrowser>[
    _MacBrowser(
      'edge',
      'Microsoft Edge',
      'Microsoft Edge',
      'Microsoft Edge Safe Storage',
    ),
    _MacBrowser(
      'chrome',
      'Google Chrome',
      'Google/Chrome',
      'Chrome Safe Storage',
    ),
    _MacBrowser(
      'brave',
      'Brave',
      'BraveSoftware/Brave-Browser',
      'Brave Safe Storage',
    ),
  ];

  static _MacBrowser? byId(String id) {
    for (final b in all) {
      if (b.id == id) return b;
    }
    return null;
  }
}

/// Reads saved logins out of Edge, Chrome and Brave on macOS, decrypting them
/// with the key from the login Keychain. Reading the Keychain shows the user a
/// system permission prompt — nothing is read until they allow it.
class MacBrowserReader implements BrowserCredentialReader {
  const MacBrowserReader({this.appSupport, this.safeStorage});

  /// Overrides for tests: where browsers keep data, and the key lookup.
  final String? appSupport;
  final Future<String> Function(String keychainService)? safeStorage;

  static const _sqlite = '/usr/bin/sqlite3';
  static const _security = '/usr/bin/security';

  @override
  bool get isSupported => Platform.isMacOS;

  String get _appSupport {
    if (appSupport != null) return appSupport!;
    final home = Platform.environment['HOME'] ?? '';
    return '$home/Library/Application Support';
  }

  /// Profiles (Default, Profile 1, …) under a browser that have a Login Data
  /// file. Returns empty — never throws — if the folder cannot be read (for
  /// example when the app sandbox denies access to other apps' data).
  List<File> _loginDataFiles(_MacBrowser b) {
    try {
      final root = Directory('$_appSupport/${b.dir}');
      if (!root.existsSync()) return const [];
      final out = <File>[];
      for (final e in root.listSync()) {
        if (e is! Directory) continue;
        // Chromium keeps signed-in account passwords in a second file.
        for (final name in ['Login Data', 'Login Data For Account']) {
          final f = File('${e.path}/$name');
          if (f.existsSync()) out.add(f);
        }
      }
      return out;
    } catch (_) {
      return const [];
    }
  }

  @override
  Future<List<DetectedBrowser>> detect() async {
    if (!isSupported) return const [];
    final out = <DetectedBrowser>[];
    for (final b in _MacBrowser.all) {
      final files = _loginDataFiles(b);
      if (files.isEmpty) continue;
      var count = 0;
      for (final f in files) {
        count += await _countRows(f);
      }
      if (count > 0) {
        out.add(DetectedBrowser(id: b.id, label: b.label, loginCount: count));
      }
    }
    return out;
  }

  @override
  Future<BrowserReadResult> read(String browserId) async {
    if (!isSupported) {
      throw const BrowserImportException(
        'Reading browser passwords is only supported on macOS.',
      );
    }
    final b = _MacBrowser.byId(browserId);
    if (b == null) {
      throw BrowserImportException('Kavach cannot read $browserId.');
    }
    final files = _loginDataFiles(b);
    if (files.isEmpty) {
      throw BrowserImportException('No ${b.label} passwords were found.');
    }
    final key = await ChromiumCrypto.deriveKey(await _safeStoragePassword(b));

    final logins = <ImportedLogin>[];
    var failed = 0;
    for (final f in files) {
      for (final row in await _rows(f)) {
        final blob = row.password;
        if (blob == null || blob.isEmpty) continue;
        final pw = await ChromiumCrypto.decryptValue(blob, key);
        if (pw == null) {
          failed++;
          continue;
        }
        if (pw.isEmpty) continue;
        logins.add(
          ImportedLogin(url: row.url, username: row.username, password: pw),
        );
      }
    }
    return BrowserReadResult(logins, failed: failed);
  }

  Future<String> _safeStoragePassword(_MacBrowser b) async {
    if (safeStorage != null) return safeStorage!(b.keychainService);
    final r = await Process.run(_security, [
      'find-generic-password',
      '-s',
      b.keychainService,
      '-w',
    ]);
    if (r.exitCode != 0) {
      throw BrowserImportException(
        'Kavach could not read the ${b.label} key from your Keychain. If you '
        'denied the prompt, try again and choose Allow — or use the export '
        'option instead.',
      );
    }
    return (r.stdout as String).trim();
  }

  /// Copies the (possibly locked) SQLite files to a temp dir and runs a query,
  /// returning its JSON rows. The caller supplies [select]; blobs must be
  /// wrapped in quote() so they arrive as hex text.
  Future<List<Map<String, dynamic>>> _query(File loginData, String sql) async {
    final tmp = await Directory.systemTemp.createTemp('kavach_br');
    try {
      final copy = '${tmp.path}/Login Data';
      await loginData.copy(copy);
      for (final suffix in const ['-wal', '-shm']) {
        final extra = File('${loginData.path}$suffix');
        if (extra.existsSync()) await extra.copy('$copy$suffix');
      }
      final r = await Process.run(_sqlite, ['-json', copy, sql]);
      if (r.exitCode != 0) return const [];
      final out = (r.stdout as String).trim();
      if (out.isEmpty) return const [];
      final decoded = jsonDecode(out);
      return [for (final row in decoded as List) row as Map<String, dynamic>];
    } catch (_) {
      return const [];
    } finally {
      try {
        await tmp.delete(recursive: true);
      } catch (_) {}
    }
  }

  Future<int> _countRows(File f) async {
    final rows = await _query(
      f,
      "SELECT count(*) AS n FROM logins "
      "WHERE blacklisted_by_user = 0 AND length(password_value) > 0",
    );
    if (rows.isEmpty) return 0;
    final n = rows.first['n'];
    return n is int ? n : int.tryParse('$n') ?? 0;
  }

  Future<List<_Row>> _rows(File f) async {
    final rows = await _query(
      f,
      "SELECT origin_url AS url, username_value AS u, "
      "quote(password_value) AS p FROM logins "
      "WHERE blacklisted_by_user = 0 AND length(password_value) > 0",
    );
    return [
      for (final row in rows)
        _Row(
          url: (row['url'] as String?) ?? '',
          username: (row['u'] as String?) ?? '',
          password: _hexBlob(row['p'] as String?),
        ),
    ];
  }

  /// sqlite3 quote() of a blob looks like `X'7631...'`; turn it back into bytes.
  static Uint8List? _hexBlob(String? quoted) {
    if (quoted == null || quoted.length < 3) return null;
    if (!quoted.startsWith("X'") || !quoted.endsWith("'")) return null;
    final hex = quoted.substring(2, quoted.length - 1);
    if (hex.isEmpty || hex.length.isOdd) return null;
    final out = Uint8List(hex.length ~/ 2);
    for (var i = 0; i < out.length; i++) {
      final byte = int.tryParse(hex.substring(i * 2, i * 2 + 2), radix: 16);
      if (byte == null) return null;
      out[i] = byte;
    }
    return out;
  }
}

class _Row {
  const _Row({
    required this.url,
    required this.username,
    required this.password,
  });
  final String url;
  final String username;
  final Uint8List? password;
}
