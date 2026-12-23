import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/otp/base32.dart';
import 'package:kavach/core/otp/totp.dart';

void main() {
  // RFC 6238 appendix B. Secrets are ASCII, repeated to the hash's key size.
  final sha1Key = 'GEZDGNBVGY3TQOJQGEZDGNBVGY3TQOJQ'; // "12345678901234567890"
  final sha256Key = Base32.encode('12345678901234567890123456789012'.codeUnits);
  final sha512Key = Base32.encode(
    '1234567890123456789012345678901234567890123456789012345678901234'
        .codeUnits,
  );

  final cases = <(int, String, String, String)>[
    // (unix seconds, sha1, sha256, sha512)
    (59, '94287082', '46119246', '90693936'),
    (1111111109, '07081804', '68084774', '25091201'),
    (1111111111, '14050471', '67062674', '99943326'),
    (1234567890, '89005924', '91819424', '93441116'),
    (2000000000, '69279037', '90698825', '38618901'),
    (20000000000, '65353130', '77737706', '47863826'),
  ];

  group('Totp.generate (RFC 6238 vectors, 8 digits, 30s)', () {
    for (final (t, s1, s256, s512) in cases) {
      final time = DateTime.fromMillisecondsSinceEpoch(t * 1000, isUtc: true);
      test('SHA1   @ $t', () {
        expect(Totp(secret: sha1Key, digits: 8).generate(time), s1);
      });
      test('SHA256 @ $t', () {
        expect(
          Totp(
            secret: sha256Key,
            digits: 8,
            algorithm: TotpAlgorithm.sha256,
          ).generate(time),
          s256,
        );
      });
      test('SHA512 @ $t', () {
        expect(
          Totp(
            secret: sha512Key,
            digits: 8,
            algorithm: TotpAlgorithm.sha512,
          ).generate(time),
          s512,
        );
      });
    }
  });

  group('Totp defaults', () {
    test('produces 6 digit, zero-padded codes', () {
      final code = Totp(secret: sha1Key)
          .generate(DateTime.fromMillisecondsSinceEpoch(59000, isUtc: true));
      expect(code, '287082');
      expect(code.length, 6);
    });

    test('secondsRemaining counts down within the period', () {
      final totp = Totp(secret: sha1Key);
      DateTime at(int s) =>
          DateTime.fromMillisecondsSinceEpoch(s * 1000, isUtc: true);
      expect(totp.secondsRemaining(at(0)), 30);
      expect(totp.secondsRemaining(at(1)), 29);
      expect(totp.secondsRemaining(at(29)), 1);
      expect(totp.secondsRemaining(at(30)), 30);
    });
  });

  group('Totp.fromUri (otpauth://)', () {
    test('parses issuer, account and parameters', () {
      final totp = Totp.fromUri(
        'otpauth://totp/Example:alice@google.com'
        '?secret=$sha1Key&issuer=Example&algorithm=SHA256&digits=8&period=60',
      );
      expect(totp.issuer, 'Example');
      expect(totp.account, 'alice@google.com');
      expect(totp.algorithm, TotpAlgorithm.sha256);
      expect(totp.digits, 8);
      expect(totp.period, 60);
    });

    test('uses defaults when optional parameters are missing', () {
      final totp = Totp.fromUri('otpauth://totp/bob?secret=$sha1Key');
      expect(totp.algorithm, TotpAlgorithm.sha1);
      expect(totp.digits, 6);
      expect(totp.period, 30);
      expect(totp.account, 'bob');
    });

    test('rejects non-totp or malformed URIs', () {
      expect(
        () => Totp.fromUri('otpauth://hotp/x?secret=$sha1Key'),
        throwsFormatException,
      );
      expect(() => Totp.fromUri('https://example.com'), throwsFormatException);
      expect(() => Totp.fromUri('otpauth://totp/x'), throwsFormatException);
    });

    test('round-trips through toUri', () {
      final original = Totp(
        secret: sha1Key,
        issuer: 'Example',
        account: 'alice',
        digits: 8,
      );
      final parsed = Totp.fromUri(original.toUri());
      expect(parsed, original);
    });
  });

  test('rejects invalid configuration', () {
    expect(() => Totp(secret: sha1Key, digits: 5), throwsArgumentError);
    expect(() => Totp(secret: sha1Key, period: 0), throwsArgumentError);
  });
}
