import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/otp/base32.dart';
import 'package:kavach/core/otp/google_migration.dart';
import 'package:kavach/core/otp/hotp.dart';
import 'package:kavach/core/otp/totp.dart';

// ── tiny protobuf writer for building test payloads ──
List<int> varint(int v) {
  final out = <int>[];
  while (v > 0x7f) {
    out.add((v & 0x7f) | 0x80);
    v >>= 7;
  }
  out.add(v);
  return out;
}

List<int> field(int n, List<int> bytes) => [
  ...varint(n << 3 | 2),
  ...varint(bytes.length),
  ...bytes,
];
List<int> vfield(int n, int v) => [...varint(n << 3), ...varint(v)];

List<int> otp({
  required List<int> secret,
  String name = '',
  String issuer = '',
  int algorithm = 1,
  int digits = 1,
  int type = 2,
  int counter = 0,
}) => [
  ...field(1, secret),
  ...field(2, utf8.encode(name)),
  ...field(3, utf8.encode(issuer)),
  ...vfield(4, algorithm),
  ...vfield(5, digits),
  ...vfield(6, type),
  if (type == 1) ...vfield(7, counter),
];

String migrationUri(List<List<int>> params) {
  final payload = [
    for (final p in params) ...field(1, p),
    ...vfield(2, 1),
    ...vfield(3, 1),
    ...vfield(4, 0),
  ];
  return 'otpauth-migration://offline?data=${Uri.encodeQueryComponent(base64Encode(payload))}';
}

void main() {
  group('HOTP (RFC 4226 appendix D)', () {
    final h = Hotp(secret: Base32.encode(utf8.encode('12345678901234567890')));
    const expected = [
      '755224',
      '287082',
      '359152',
      '969429',
      '338314',
      '254676',
      '287922',
      '162583',
      '399871',
      '520489',
    ];
    test('matches every published vector', () {
      for (var i = 0; i < expected.length; i++) {
        expect(h.generate(i), expected[i], reason: 'counter $i');
      }
    });

    test('parses and writes otpauth://hotp with a counter', () {
      final u = Hotp.fromUri(
        'otpauth://hotp/Acme:bob?secret=GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ&counter=5&issuer=Acme',
      );
      expect(u.counter, 5);
      expect(u.issuer, 'Acme');
      expect(u.generate(u.counter), isNotEmpty);
      expect(Hotp.fromUri(u.toUri()).counter, 5);
    });

    test('next() returns a new HOTP with the counter advanced', () {
      expect(h.next().counter, h.counter + 1);
    });

    test('rejects a wrong scheme or missing counter', () {
      expect(
        () => Hotp.fromUri('otpauth://totp/x?secret=AAAA'),
        throwsFormatException,
      );
      expect(
        () => Hotp.fromUri('otpauth://hotp/x?secret=GEZDGNBV'),
        throwsFormatException,
      );
    });
  });

  group('Steam Guard codes', () {
    final secret = Base32.encode(utf8.encode('12345678901234567890'));
    final steam = Totp(
      secret: secret,
      issuer: 'Steam',
      encoder: TotpEncoder.steam,
    );

    test('are five characters from the Steam alphabet', () {
      final code = steam.generate(DateTime.utc(2026, 1, 1, 12));
      expect(code, matches(RegExp(r'^[23456789BCDFGHJKMNPQRTVWXY]{5}$')));
    });

    test('are stable within a period and change across periods', () {
      final t = DateTime.utc(2026, 1, 1, 12, 0, 0);
      expect(
        steam.generate(t),
        steam.generate(t.add(const Duration(seconds: 29))),
      );
      expect(
        steam.generate(t),
        isNot(steam.generate(t.add(const Duration(seconds: 90)))),
      );
    });

    test('round-trip through otpauth with encoder=steam', () {
      final back = Totp.fromUri(steam.toUri());
      expect(back.encoder, TotpEncoder.steam);
      expect(
        back.generate(DateTime.utc(2026, 1, 1)),
        steam.generate(DateTime.utc(2026, 1, 1)),
      );
    });

    test('numeric codes are unaffected', () {
      expect(
        Totp(secret: secret).generate(DateTime.utc(2026, 1, 1)),
        matches(RegExp(r'^\d{6}$')),
      );
    });
  });

  group('Google Authenticator migration import', () {
    test('reads TOTP accounts with name, issuer, digits and algorithm', () {
      final uri = migrationUri([
        otp(
          secret: utf8.encode('12345678901234567890'),
          name: 'ann@x.io',
          issuer: 'GitHub',
        ),
        otp(
          secret: [1, 2, 3, 4, 5, 6, 7, 8, 9, 10],
          name: 'AWS:root',
          algorithm: 2,
          digits: 2,
        ),
      ]);
      final r = GoogleMigration.parse(uri);
      expect(r.totps, hasLength(2));
      expect(r.totps[0].issuer, 'GitHub');
      expect(r.totps[0].account, 'ann@x.io');
      expect(r.totps[0].digits, 6);
      expect(r.totps[1].algorithm, TotpAlgorithm.sha256);
      expect(r.totps[1].digits, 8);
      expect(r.totps[1].account, 'root');
      expect(r.totps[1].issuer, 'AWS');
      expect(r.skipped, 0);
      // The imported secret equals the original bytes.
      expect(
        Base32.decode(r.totps[0].secret),
        utf8.encode('12345678901234567890'),
      );
    });

    test('keeps HOTP accounts separate and counts unsupported ones', () {
      final uri = migrationUri([
        otp(secret: [1, 2, 3, 4, 5], name: 'h', type: 1, counter: 9),
        otp(secret: [1, 2, 3, 4, 5], name: 'md5', algorithm: 4),
        otp(secret: [], name: 'empty'),
      ]);
      final r = GoogleMigration.parse(uri);
      expect(r.hotps.single.counter, 9);
      expect(r.totps, isEmpty);
      expect(r.skipped, 2);
    });

    test('rejects other schemes, missing data and garbage', () {
      expect(() => GoogleMigration.parse('https://x'), throwsFormatException);
      expect(
        () => GoogleMigration.parse('otpauth-migration://offline'),
        throwsFormatException,
      );
      expect(
        () => GoogleMigration.parse('otpauth-migration://offline?data=@@@'),
        throwsFormatException,
      );
      expect(
        () => GoogleMigration.parse(
          'otpauth-migration://offline?data=${base64Encode([0x0a, 0x7f, 1])}',
        ),
        throwsFormatException,
      );
    });

    test('never crashes on random bytes', () {
      for (var i = 0; i < 200; i++) {
        final bytes = Uint8List.fromList(
          List.generate(i % 40, (j) => (i * 31 + j * 17) & 0xff),
        );
        final uri =
            'otpauth-migration://offline?data=${Uri.encodeQueryComponent(base64Encode(bytes))}';
        try {
          GoogleMigration.parse(uri);
        } on FormatException {
          // expected
        }
      }
    });
  });
}
