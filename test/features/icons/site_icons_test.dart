import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/icons/icon_fetcher.dart';
import 'package:kavach/features/icons/site_icons.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final png = Uint8List.fromList([0x89, 0x50, 0x4E, 0x47, 1, 2, 3]);

(IconFetcher, List<String>) fetcher(
  http.Response Function(http.Request) answer,
) {
  final asked = <String>[];
  return (
    IconFetcher(
      client: MockClient((r) async {
        asked.add(r.url.toString());
        return answer(r);
      }),
    ),
    asked,
  );
}

VaultEntry site(String id, String url) =>
    VaultEntry(id: id, title: id, url: url, updatedAt: DateTime.utc(2026));

Future<void> idle() => Future<void>.delayed(const Duration(milliseconds: 200));

void main() {
  group('fetcher', () {
    test('takes /favicon.ico from the site itself', () async {
      final (f, asked) = fetcher((_) => http.Response.bytes(png, 200));
      expect(await f.fetch('vm.example.com'), png);
      expect(asked, ['https://vm.example.com/favicon.ico']);
    });

    test('falls back to the page icon link', () async {
      final (f, _) = fetcher(
        (r) => switch (r.url.path) {
          '/' => http.Response('<link rel="shortcut icon" href="/i.png">', 200),
          '/i.png' => http.Response.bytes(png, 200),
          _ => http.Response('', 404),
        },
      );
      expect(await f.fetch('example.com'), png);
    });

    test('never asks another domain or plain http', () async {
      final (f, asked) = fetcher(
        (r) => r.url.path == '/'
            ? http.Response(
                '<link rel=icon href="https://cdn.tracker.net/i.png">'
                '<link rel=icon href="http://example.com/i.png">',
                200,
              )
            : http.Response(
                '',
                302,
                headers: {'location': 'https://icons.other.org/x'},
              ),
      );
      expect(await f.fetch('example.com'), isNull);
      expect(
        asked.every(
          (u) => RegExp(r'^https://(www\.)?example\.com/').hasMatch(u),
        ),
        isTrue,
      );
    });

    test('tries www when the bare domain serves a page instead', () async {
      final (f, _) = fetcher(
        (r) => r.url.host == 'www.example.com'
            ? http.Response.bytes(png, 200)
            : http.Response('<html></html>', 200),
      );
      expect(await f.fetch('example.com'), png);
    });

    test('a subdomain without an icon borrows its main domain\'s', () async {
      final (f, asked) = fetcher(
        (r) => r.url.host == 'example.com'
            ? http.Response.bytes(png, 200)
            : http.Response('', 404),
      );
      expect(await f.fetch('app.example.com'), png);
      expect(asked.first, 'https://app.example.com/favicon.ico');
    });

    test('an address or local name has nothing to fall back to', () async {
      final (f, asked) = fetcher((_) => http.Response('', 404));
      await f.fetch('192.168.1.2');
      await f.fetch('nas');
      expect(asked.map((u) => Uri.parse(u).host).toSet(), {
        '192.168.1.2',
        'nas',
      });
    });

    test('rejects things that are not images or are too big', () async {
      final (f, _) = fetcher((_) => http.Response('<html>nope</html>', 200));
      expect(await f.fetch('example.com'), isNull);
      final (g, _) = fetcher(
        (_) => http.Response.bytes([
          ...png,
          ...List.filled(IconFetcher.maxIcon, 0),
        ], 200),
      );
      expect(await g.fetch('example.com'), isNull);
    });
  });

  group('cache', () {
    late VaultRepository repo;
    late InMemoryIconStore store;
    setUp(() async {
      repo = VaultRepository(
        store: InMemoryVaultStore(),
        crypto: VaultCrypto(params: KdfParams.testOnly),
      );
      await repo.create('correct horse battery staple');
      store = InMemoryIconStore();
    });

    test('nothing is fetched until turned on', () async {
      final (f, asked) = fetcher((_) => http.Response.bytes(png, 200));
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      expect(icons.iconFor('example.com'), isNull);
      await idle();
      expect(asked, isEmpty);
    });

    test('is encrypted, reused after restart, deleted when off', () async {
      final (f, asked) = fetcher((_) => http.Response.bytes(png, 200));
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      await icons.setEnabled(true);
      icons.iconFor('example.com');
      await idle();
      expect(icons.iconFor('example.com'), png);
      expect(latin1.decode(store.data!), isNot(contains('example.com')));

      final again = SiteIcons(repo: repo, store: store, fetcher: f);
      await again.setEnabled(true);
      expect(again.iconFor('example.com'), png);
      expect(asked, hasLength(1));
      await again.setEnabled(false);
      expect(store.data, isNull);
      expect(again.iconFor('example.com'), isNull);
    });

    test('a site without an icon is not asked again straight away', () async {
      final (f, asked) = fetcher((_) => http.Response('', 404));
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      await icons.setEnabled(true);
      icons.iconFor('example.com');
      await idle();
      final n = asked.length;
      icons.iconFor('example.com');
      await idle();
      expect(asked, hasLength(n));
    });

    test('fetches every entry, and keeps an icon that stops loading', () async {
      var up = true;
      var now = DateTime(2026);
      final (f, asked) = fetcher(
        (_) => up ? http.Response.bytes(png, 200) : http.Response('', 503),
      );
      final icons = SiteIcons(
        repo: repo,
        store: store,
        fetcher: f,
        clock: () => now,
      );
      await icons.setEnabled(true);
      await icons.track([site('1', 'a.example.org'), site('2', 'other.net')]);
      await idle();
      expect(asked, hasLength(2));
      up = false;
      now = now.add(const Duration(days: 8));
      await icons.track([site('1', 'a.example.org')]);
      await idle();
      expect(asked.length, greaterThan(2));
      expect(icons.iconFor('a.example.org'), png);
    });

    test('refresh fetches again at once, even icons still fresh', () async {
      var body = png;
      var up = true;
      final (f, asked) = fetcher(
        (_) => up ? http.Response.bytes(body, 200) : http.Response('', 503),
      );
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      final entries = [site('1', 'example.com')];
      await icons.refresh(entries);
      await idle();
      expect(asked, isEmpty, reason: 'off: nothing fetched');

      await icons.setEnabled(true);
      await icons.track(entries);
      await idle();
      body = Uint8List.fromList([...png, 9]);
      await icons.refresh(entries);
      await idle();
      expect(icons.iconFor('example.com'), body);

      up = false;
      await icons.refresh(entries);
      await idle();
      expect(icons.iconFor('example.com'), body, reason: 'old one kept');
    });

    test('refresh retries a site that had no icon', () async {
      var found = false;
      final (f, _) = fetcher(
        (_) => found ? http.Response.bytes(png, 200) : http.Response('', 404),
      );
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      final entries = [site('1', 'example.com')];
      await icons.setEnabled(true);
      await icons.track(entries);
      await idle();
      found = true;
      await icons.refresh(entries);
      await idle();
      expect(icons.iconFor('example.com'), png);
    });

    test('an app login adds no site of its own', () {
      expect(
        SiteIcons.hostsOf([
          site('1', 'android://hash@com.twitter.android/'),
          site('2', 'https://twitter.com'),
        ]),
        {'twitter.com'},
      );
    });

    test('a subnet group is not treated as a website', () {
      expect(
        SiteIcons.hostsOf([
          site('1', 'http://192.168.1.2'),
          site('2', 'http://192.168.1.3'),
        ]),
        {'192.168.1.2', '192.168.1.3'},
      );
    });

    test('shared icons are limited to sites in this vault', () async {
      await repo.upsert(site('1', 'mine.org'));
      final (f, _) = fetcher((_) => http.Response('', 404));
      final icons = SiteIcons(repo: repo, store: store, fetcher: f);
      await icons.import({'mine.org': png});
      expect(icons.export(), isEmpty, reason: 'off: nothing kept or sent');
      await icons.setEnabled(true);
      await icons.import({'mine.org': png, 'not-mine.org': png});
      expect(icons.export().keys, ['mine.org']);
    });
  });
}
