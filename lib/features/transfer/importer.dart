import 'dart:convert';
import 'dart:typed_data';

import '../../core/crypto/vault_crypto.dart';
import '../vault/domain/vault_entry.dart';
import 'chromium_import.dart';
import 'csv.dart';

enum ImportFormat { bitwardenCsv, bitwardenJson, kavachCsv, genericCsv }

class ImportException implements Exception {
  const ImportException(this.message);
  final String message;
  @override
  String toString() => message;
}

class ImportResult {
  const ImportResult(this.format, this.entries, this.skipped);
  final ImportFormat format;
  final List<VaultEntry> entries;
  final int skipped;
}

/// Imports other managers' exports. Imported entries always get fresh ids so
/// an import can never overwrite an existing entry.
abstract final class Importer {
  static ImportResult parse(
    String input, {
    required DateTime now,
    required String Function() newId,
  }) {
    final text = input.trim();
    if (text.isEmpty) throw const ImportException('The file is empty.');
    if (text.startsWith('{')) return _bitwardenJson(text, now, newId);
    final List<List<String>> rows;
    try {
      rows = Csv.parse(input);
    } on FormatException {
      throw const ImportException('This is not a valid CSV file.');
    }
    if (rows.length < 2) throw const ImportException('No rows were found.');
    return _csv(rows, now, newId);
  }

  static Future<List<VaultEntry>> decryptExport(
    Uint8List bytes,
    String password,
    VaultCrypto crypto,
  ) async {
    final opened = await crypto.decrypt(bytes, password);
    opened.key.destroy();
    final m = jsonDecode(utf8.decode(opened.plaintext)) as Map<String, dynamic>;
    return [
      for (final e in m['entries'] as List)
        VaultEntry.fromJson(e as Map<String, dynamic>),
    ];
  }

  /// Turns logins read straight from a browser into vault entries, titled by
  /// their site. Fresh ids, so they only ever add.
  static List<VaultEntry> fromBrowserLogins(
    List<ImportedLogin> logins, {
    required DateTime now,
    required String Function() newId,
  }) => [
    for (final l in logins)
      VaultEntry(
        id: newId(),
        title: titleForUrl(l.url, l.username),
        updatedAt: now,
        type: EntryType.login,
        username: l.username,
        password: l.password,
        url: l.url,
      ),
  ];

  /// A readable title from a login URL: the host without a leading "www.",
  /// falling back to the username, then "(untitled)".
  static String titleForUrl(String url, String fallback) {
    try {
      var host = Uri.parse(url).host;
      if (host.startsWith('www.')) host = host.substring(4);
      if (host.isNotEmpty) return host;
    } catch (_) {}
    return fallback.isNotEmpty ? fallback : '(untitled)';
  }

  // ── CSV ──

  static const _aliases = <String, List<String>>{
    'title': ['title', 'name', 'item', 'account'],
    'url': ['url', 'website', 'login_uri', 'uri', 'web site'],
    'username': ['username', 'login_username', 'user', 'login', 'email'],
    'password': ['password', 'login_password', 'pass'],
    'notes': ['notes', 'note', 'extra', 'comments'],
    'totp': ['totp', 'login_totp', 'otpauth', 'otp'],
    'folder': ['folder', 'group', 'grouping', 'tags'],
    'favorite': ['favorite', 'favourite'],
    'type': ['type'],
  };

  static ImportResult _csv(
    List<List<String>> rows,
    DateTime now,
    String Function() newId,
  ) {
    final header = rows.first.map((h) => h.trim().toLowerCase()).toList();
    int? col(String key) {
      for (final a in _aliases[key]!) {
        final i = header.indexOf(a);
        if (i >= 0) return i;
      }
      return null;
    }

    final cTitle = col('title');
    final cPass = col('password');
    final cUser = col('username');
    if (cTitle == null ||
        (cPass == null && cUser == null && col('notes') == null)) {
      throw const ImportException(
        'Unrecognised columns. Expected at least a title and a password.',
      );
    }
    final isBitwarden =
        header.contains('login_password') && header.contains('reprompt');
    final isKavach =
        header.contains('rotation_days') && header.contains('tags');
    String cell(List<String> r, int? i) =>
        i == null || i >= r.length ? '' : r[i].trim();
    String raw(List<String> r, int? i) =>
        i == null || i >= r.length ? '' : r[i];

    final cUrl = col('url'),
        cNotes = col('notes'),
        cTotp = col('totp'),
        cFolder = col('folder'),
        cFav = col('favorite'),
        cType = col('type');
    final cExpires = header.indexOf('expires');
    final cRot = header.indexOf('rotation_days');
    final out = <VaultEntry>[];
    var skipped = 0;
    for (final r in rows.skip(1)) {
      final title = cell(r, cTitle);
      final pw = raw(r, cPass);
      if (title.isEmpty && pw.isEmpty) {
        skipped++;
        continue;
      }
      final typeText = cell(r, cType).toLowerCase();
      var type = EntryType.login;
      if (isKavach) {
        type = EntryType.values.firstWhere(
          (t) => t.name.toLowerCase() == typeText,
          orElse: () => EntryType.login,
        );
      } else if (typeText == 'note' || typeText == 'secure note') {
        type = EntryType.note;
      }
      final folder = cell(r, cFolder);
      final tags = isKavach
          ? folder.split(';').where((t) => t.isNotEmpty).toList()
          : [if (folder.isNotEmpty) folder];
      final totp = cell(r, cTotp);
      out.add(
        VaultEntry(
          id: newId(),
          title: title.isEmpty ? '(untitled)' : title,
          updatedAt: now,
          type: type,
          username: cell(r, cUser),
          password: pw,
          url: cell(r, cUrl),
          notes: raw(r, cNotes),
          tags: tags,
          favorite: const {
            '1',
            'true',
            'yes',
          }.contains(cell(r, cFav).toLowerCase()),
          totpUri: totp.startsWith('otpauth://') ? totp : null,
          expiresAt: isKavach ? DateTime.tryParse(cell(r, cExpires)) : null,
          rotationDays: isKavach ? int.tryParse(cell(r, cRot)) : null,
        ),
      );
    }
    return ImportResult(
      isKavach
          ? ImportFormat.kavachCsv
          : isBitwarden
          ? ImportFormat.bitwardenCsv
          : ImportFormat.genericCsv,
      out,
      skipped,
    );
  }

  // ── Bitwarden JSON ──

  static ImportResult _bitwardenJson(
    String text,
    DateTime now,
    String Function() newId,
  ) {
    final Object? decoded;
    try {
      decoded = jsonDecode(text);
    } on FormatException {
      throw const ImportException('This is not valid JSON.');
    }
    if (decoded is! Map<String, dynamic> || decoded['items'] is! List) {
      throw const ImportException('Not a Bitwarden export.');
    }
    if (decoded['encrypted'] == true) {
      throw const ImportException(
        'This Bitwarden export is encrypted. Export it again as unencrypted '
        'JSON, import it here, then delete the file.',
      );
    }
    final folders = {
      for (final f in (decoded['folders'] as List? ?? const []))
        (f as Map)['id'] as String: f['name'] as String,
    };
    final out = <VaultEntry>[];
    var skipped = 0;
    for (final raw in decoded['items'] as List) {
      final item = raw as Map<String, dynamic>;
      final login = item['login'] as Map<String, dynamic>?;
      final type = item['type'];
      if (type != 1 && type != 2) {
        skipped++; // cards and identities are not supported
        continue;
      }
      final uris = (login?['uris'] as List?) ?? const [];
      final totp = login?['totp'] as String?;
      final folder = folders[item['folderId']];
      out.add(
        VaultEntry(
          id: newId(),
          title: (item['name'] as String?) ?? '(untitled)',
          updatedAt: now,
          type: type == 2 ? EntryType.note : EntryType.login,
          username: (login?['username'] as String?) ?? '',
          password: (login?['password'] as String?) ?? '',
          url: uris.isEmpty
              ? ''
              : ((uris.first as Map)['uri'] as String?) ?? '',
          notes: (item['notes'] as String?) ?? '',
          tags: [?folder],
          favorite: item['favorite'] == true,
          totpUri: totp != null && totp.startsWith('otpauth://') ? totp : null,
        ),
      );
    }
    return ImportResult(ImportFormat.bitwardenJson, out, skipped);
  }
}
