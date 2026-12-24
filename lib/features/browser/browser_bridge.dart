import 'dart:convert';
import 'dart:math';

import 'package:crypto/crypto.dart';

import '../../core/otp/totp.dart';
import '../autofill/domain/autofill_matcher.dart';
import '../autofill/domain/autofill_request.dart';
import '../vault/data/vault_repository.dart';
import '../vault/domain/vault_entry.dart';

/// Asks the user whether to pair a browser showing [code].
typedef ApprovePairing = Future<bool> Function(String name, String code);

/// Answers the browser extension. Only a paired browser is told anything, and
/// a password only for the site it belongs to. The URL comes from the
/// browser's tab, never from page content.
class BrowserBridge {
  BrowserBridge({
    required this.repo,
    required this.approve,
    required this.onChanged,
    this.onPaired,
    required this.clock,
    required this.newId,
  });

  final VaultRepository repo;
  final ApprovePairing approve;
  final void Function() onChanged;
  final void Function()? onPaired;
  final DateTime Function() clock;
  final String Function() newId;

  /// Where paired browsers are kept in the vault.
  static const metaKey = 'browsers';
  var _pairing = false;

  static List<Map<String, dynamic>> _browsersIn(VaultRepository repo) => [
    for (final b in (repo.meta[metaKey] as List?) ?? const [])
      Map<String, dynamic>.from(b as Map),
  ];

  /// Names of the paired browsers.
  static List<String> pairedIn(VaultRepository repo) => [
    for (final b in _browsersIn(repo)) b['name'] as String,
  ];

  List<Map<String, dynamic>> get _browsers => _browsersIn(repo);

  static String _hash(String token) =>
      sha256.convert(utf8.encode(token)).toString();

  Map<String, Object?> _error(String code) => {'error': code};

  Future<Map<String, Object?>> handle(Map<String, Object?> request) async {
    if (!repo.isUnlocked) return _error('locked');
    String text(String key) {
      final v = request[key];
      return v is String ? v : '';
    }

    final type = text('type');
    if (type == 'pair') return _pair(text('name'), text('code'));
    if (!const {'logins', 'secret', 'check', 'save'}.contains(type)) {
      return _error('bad-request');
    }
    final hash = _hash(text('token'));
    if (!_browsers.any((b) => b['hash'] == hash)) return _error('unpaired');
    final page = _page(text('url'));
    if (page == null) return _error('insecure');
    final matches = _matches(page);
    switch (type) {
      case 'logins':
        return {
          'logins': [
            for (final e in matches)
              {
                'id': e.id,
                'title': e.title,
                'username': e.username,
                'hasTotp': e.totpUri != null,
              },
          ],
        };
      case 'secret':
        final e = matches.where((e) => e.id == text('id')).firstOrNull;
        if (e == null) return _error('no-match');
        return {
          'username': e.username,
          'password': e.password,
          'totp': _code(e),
        };
      default:
        final username = text('username'), password = text('password');
        final known = matches.where((e) => e.username == username).toList();
        final action = password.isEmpty
            ? 'none'
            : known.isEmpty
            ? 'new'
            : known.any((e) => e.password == password)
            ? 'none'
            : 'update';
        if (type == 'check') {
          return {
            'action': action,
            'title': action == 'update' ? known.first.title : page.host,
          };
        }
        if (action == 'none') return {'saved': false};
        await repo.upsert(
          action == 'update'
              ? known.first.copyWith(password: password, updatedAt: clock())
              : VaultEntry(
                  id: newId(),
                  title: page.host,
                  url: page.origin,
                  username: username,
                  password: password,
                  updatedAt: clock(),
                ),
        );
        onChanged();
        return {'saved': true};
    }
  }

  Future<Map<String, Object?>> _pair(String name, String code) async {
    if (!RegExp(r'^\d{6}$').hasMatch(code) || name.isEmpty) {
      return _error('bad-request');
    }
    if (_pairing) return _error('busy');
    _pairing = true;
    try {
      final label = name.length > 40 ? name.substring(0, 40) : name;
      if (!await approve(label, code)) return _error('refused');
      if (!repo.isUnlocked) return _error('locked');
      final r = Random.secure();
      final token = base64Url.encode(List.generate(32, (_) => r.nextInt(256)));
      await repo.setMeta(metaKey, [
        ..._browsers,
        {'name': label, 'hash': _hash(token)},
      ]);
      onPaired?.call();
      return {'token': token};
    } finally {
      _pairing = false;
    }
  }

  /// HTTPS, or plain HTTP to a machine on the local network.
  static Uri? _page(String url) {
    final u = Uri.tryParse(url);
    if (u == null || u.host.isEmpty) return null;
    if (u.scheme == 'https') return u;
    if (u.scheme == 'http' && _isLocal(u.host)) return u;
    return null;
  }

  static bool _isLocal(String host) =>
      host == 'localhost' ||
      host.endsWith('.local') ||
      RegExp(r'^(127|10|192\.168|172\.(1[6-9]|2\d|3[01]))(\.\d{1,3})+$')
          .hasMatch(host);

  List<VaultEntry> _matches(Uri page) {
    final found = AutofillMatcher.match(
      repo.entries,
      AutofillRequest(
        mode: AutofillMode.fill,
        packageName: 'com.android.chrome',
        certSha256: '',
        webDomain: page.host.toLowerCase(),
      ),
    );
    // A login saved for HTTPS is not typed into an unencrypted page.
    if (page.scheme == 'https') return found;
    return [
      for (final e in found)
        if (!e.url.startsWith('https:')) e,
    ];
  }

  String? _code(VaultEntry e) {
    final uri = e.totpUri;
    if (uri == null) return null;
    try {
      return Totp.fromUri(uri).generate(clock());
    } on Object {
      return null;
    }
  }
}
