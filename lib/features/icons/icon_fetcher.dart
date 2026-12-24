import 'dart:async';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

import '../autofill/domain/autofill_matcher.dart';

/// Gets a website's icon from the website itself. No icon service is used, so
/// no third party learns which sites are in the vault: only HTTPS, and only
/// addresses under the same main domain, including after redirects.
class IconFetcher {
  IconFetcher({http.Client? client, this.timeout = const Duration(seconds: 6)})
    : _client = client ?? http.Client();

  final http.Client _client;
  final Duration timeout;

  static const maxIcon = 200 * 1024;
  static const _maxPage = 512 * 1024;

  /// The site's own icon, else that of `www.` or the main domain: many
  /// sign-in subdomains have none. All three have the same owner.
  Future<Uint8List?> fetch(String host) async {
    final main = Domains.registrable(host);
    final named = main.contains('.') && !RegExp(r'^[\d.]+$').hasMatch(main);
    for (final h in {
      host,
      if (named) ...['www.$host', main, 'www.$main'],
    }) {
      if (h.startsWith('www.www.')) continue;
      final icon = await _fetchFrom(h);
      if (icon != null) return icon;
    }
    return null;
  }

  Future<Uint8List?> _fetchFrom(String host) async {
    final direct = await _get(Uri.https(host, '/favicon.ico'), host, maxIcon);
    if (direct != null && isImage(direct.body)) return direct.body;
    final page = await _get(Uri.https(host, '/'), host, _maxPage);
    if (page == null) return null;
    final html = String.fromCharCodes(page.body);
    for (final tag in RegExp(
      r'<link\b[^>]*>',
      caseSensitive: false,
    ).allMatches(html).map((m) => m[0]!)) {
      final rel = _attribute(tag, 'rel')?.toLowerCase();
      final href = _attribute(tag, 'href');
      if (rel == null || href == null || !rel.contains('icon')) continue;
      final Uri url;
      try {
        url = page.url.resolve(href.replaceAll('&amp;', '&'));
      } on FormatException {
        continue;
      }
      final icon = await _get(url, host, maxIcon);
      if (icon != null && isImage(icon.body)) return icon.body;
    }
    return null;
  }

  static String? _attribute(String tag, String name) {
    final m = RegExp(
      '\\b$name\\s*=\\s*(?:"([^"]*)"|\'([^\']*)\'|([^\\s>]+))',
      caseSensitive: false,
    ).firstMatch(tag);
    return m == null ? null : m[1] ?? m[2] ?? m[3];
  }

  Future<({Uint8List body, Uri url})?> _get(
    Uri url,
    String host,
    int limit,
  ) async {
    final home = Domains.registrable(host);
    var next = url;
    try {
      for (var hop = 0; hop < 4; hop++) {
        if (next.scheme != 'https' || Domains.registrable(next.host) != home) {
          return null;
        }
        final request = http.Request('GET', next)..followRedirects = false;
        final r = await _client.send(request).timeout(timeout);
        final location = r.headers['location'];
        if (r.statusCode >= 300 && r.statusCode < 400 && location != null) {
          unawaited(r.stream.listen((_) {}).cancel());
          next = next.resolve(location);
          continue;
        }
        if (r.statusCode != 200) {
          unawaited(r.stream.listen((_) {}).cancel());
          return null;
        }
        final bytes = BytesBuilder(copy: false);
        await for (final chunk in r.stream.timeout(timeout)) {
          bytes.add(chunk);
          if (bytes.length > limit) return null;
        }
        return (body: bytes.takeBytes(), url: next);
      }
    } catch (_) {
      // Offline, bad certificate, not a web server: no icon.
    }
    return null;
  }

  /// PNG, JPEG, GIF, ICO or WebP, by signature.
  static bool isImage(Uint8List b) {
    bool starts(List<int> s, [int at = 0]) =>
        b.length >= at + s.length &&
        Iterable<int>.generate(s.length).every((i) => b[at + i] == s[i]);
    return starts([0x89, 0x50, 0x4E, 0x47]) ||
        starts([0xFF, 0xD8, 0xFF]) ||
        starts([0x47, 0x49, 0x46, 0x38]) ||
        starts([0, 0, 1, 0]) ||
        (starts([0x52, 0x49, 0x46, 0x46]) &&
            starts([0x57, 0x45, 0x42, 0x50], 8));
  }

  void close() => _client.close();
}
