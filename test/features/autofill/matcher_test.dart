import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/autofill/domain/autofill_matcher.dart';
import 'package:kavach/features/autofill/domain/autofill_request.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

const cert = 'ab12';
VaultEntry e(
  String id, {
  String url = '',
  List<String> targets = const [],
  String user = 'ann',
  EntryType type = EntryType.login,
}) => VaultEntry(
  id: id,
  title: id,
  username: user,
  password: 'pw',
  url: url,
  autofillTargets: targets,
  type: type,
  updatedAt: DateTime.utc(2026),
);

AutofillRequest app(String pkg, {String c = cert, String? web}) =>
    AutofillRequest(
      mode: AutofillMode.fill,
      packageName: pkg,
      certSha256: c,
      webDomain: web,
    );

void main() {
  group('registrableDomain', () {
    test('keeps the name a person registered', () {
      expect(Domains.registrable('accounts.google.com'), 'google.com');
      expect(Domains.registrable('www.bbc.co.uk'), 'bbc.co.uk');
      expect(Domains.registrable('login.example.com.au'), 'example.com.au');
      expect(Domains.registrable('GitHub.com.'), 'github.com');
      expect(Domains.registrable('localhost'), 'localhost');
      expect(Domains.registrable('192.168.1.10'), '192.168.1.10');
    });

    test('reads hosts from urls and bare names', () {
      expect(
        Domains.hostOf('https://Accounts.Google.com/signin?x=1'),
        'accounts.google.com',
      );
      expect(Domains.hostOf('github.com/login'), 'github.com');
      expect(Domains.hostOf('http://user:pw@intranet:8080/'), 'intranet');
      expect(Domains.hostOf(''), isNull);
      expect(Domains.hostOf('not a url at all'), isNull);
    });
  });

  group('apps', () {
    test('an app linked with the same certificate matches', () {
      final m = AutofillMatcher.match([
        e('gh', targets: ['android:com.github.android:$cert']),
        e('other'),
      ], app('com.github.android'));
      expect(m.map((x) => x.id), ['gh']);
    });

    test('the same package signed by someone else does not match', () {
      final m = AutofillMatcher.match([
        e('gh', targets: ['android:com.github.android:$cert']),
      ], app('com.github.android', c: 'evil'));
      expect(m, isEmpty);
    });

    test('a web domain claimed by a non-browser app is ignored', () {
      final m = AutofillMatcher.match([
        e('bank', url: 'https://mybank.com'),
      ], app('com.fake.bank', web: 'mybank.com'));
      expect(m, isEmpty);
    });

    test('notes and TOTP-only entries are never offered', () {
      final m = AutofillMatcher.match([
        e('n', targets: ['android:a.b:$cert'], type: EntryType.note),
        e('t', targets: ['android:a.b:$cert'], type: EntryType.totpOnly),
      ], app('a.b'));
      expect(m, isEmpty);
    });
  });

  group('browsers', () {
    test('a known browser matches by registrable domain of url or target', () {
      final entries = [
        e('google', url: 'https://accounts.google.com'),
        e('gmail', targets: ['web:gmail.com']),
        e('gh', url: 'github.com'),
      ];
      final m = AutofillMatcher.match(
        entries,
        app('com.android.chrome', web: 'mail.google.com'),
      );
      expect(m.map((x) => x.id), ['google']);
    });

    test('exact host matches rank before same-site matches', () {
      final entries = [
        e('site', url: 'https://example.com'),
        e('exact', url: 'https://login.example.com'),
      ];
      final m = AutofillMatcher.match(
        entries,
        app('org.mozilla.firefox', web: 'login.example.com'),
      );
      expect(m.map((x) => x.id), ['exact', 'site']);
    });

    test('lookalike domains do not match', () {
      final m = AutofillMatcher.match([
        e('gh', url: 'github.com'),
      ], app('com.android.chrome', web: 'github.com.evil.io'));
      expect(m, isEmpty);
    });
  });

  group('remembering', () {
    test('an app target pins package and certificate', () {
      expect(AutofillMatcher.targetFor(app('com.x')), 'android:com.x:$cert');
    });

    test('a browser target is the site, not the browser', () {
      expect(
        AutofillMatcher.targetFor(
          app('com.android.chrome', web: 'www.github.com'),
        ),
        'web:github.com',
      );
    });

    test('linking adds the target once', () {
      final linked = AutofillMatcher.link(e('a'), app('com.x'));
      expect(AutofillMatcher.link(linked, app('com.x')).autofillTargets, [
        'android:com.x:$cert',
      ]);
    });
  });

  test('requests come from the platform as maps', () {
    final r = AutofillRequest.fromMap({
      'mode': 'save',
      'packageName': 'com.x',
      'certSha256': 'c',
      'webDomain': 'site.com',
      'appLabel': 'X App',
      'username': 'ann',
      'password': 'secret',
    });
    expect(r.mode, AutofillMode.save);
    expect(r.appLabel, 'X App');
    expect(r.password, 'secret');
    expect(r.displayName, 'site.com');
    expect(app('com.x').displayName, 'com.x');
  });
}
