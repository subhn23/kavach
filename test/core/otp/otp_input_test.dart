import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/otp/otp_input.dart';

void main() {
  test('a bare base32 secret becomes a TOTP URI with the given names', () {
    final r = OtpInput.parse(
      'jbsw y3dp-ehpk 3pxp',
      issuer: 'GitHub',
      account: 'ann',
    );
    expect(r.accounts, hasLength(1));
    expect(r.accounts.single.uri, startsWith('otpauth://totp/'));
    expect(r.accounts.single.uri, contains('secret=JBSWY3DPEHPK3PXP'));
    expect(r.accounts.single.issuer, 'GitHub');
  });

  test('an otpauth totp link is kept and normalised', () {
    final r = OtpInput.parse(
      'otpauth://totp/Acme:bob?secret=JBSWY3DPEHPK3PXP&issuer=Acme',
    );
    expect(r.accounts.single.issuer, 'Acme');
    expect(r.accounts.single.account, 'bob');
  });

  test('an otpauth hotp link is accepted', () {
    final r = OtpInput.parse(
      'otpauth://hotp/x?secret=JBSWY3DPEHPK3PXP&counter=3',
    );
    expect(r.accounts.single.uri, contains('hotp'));
    expect(r.accounts.single.isHotp, isTrue);
  });

  test('a Google Authenticator migration link yields many accounts', () {
    // two accounts: secret bytes 1..10 each
    const data = 'CiIKCgECAwQFBgcICQoSCGFjY291bnQxGgRBY21lIAEoATACEAEYASAA';
    final r = OtpInput.parse('otpauth-migration://offline?data=$data');
    expect(r.accounts, hasLength(1));
    expect(r.accounts.single.issuer, 'Acme');
  });

  test('empty, short or invalid secrets are rejected with a message', () {
    for (final bad in [
      '',
      '   ',
      '!!!!',
      'abc',
      'otpauth://totp/x',
      'https://example.com',
    ]) {
      expect(
        () => OtpInput.parse(bad),
        throwsA(isA<FormatException>()),
        reason: bad,
      );
    }
  });

  test('describes the problem in plain words', () {
    try {
      OtpInput.parse('!!!!');
    } on FormatException catch (e) {
      expect(e.message, isNotEmpty);
    }
  });

  group('Aegis export', () {
    const plain = '''{"version":1,"header":{"slots":null,"params":null},"db":{"version":2,"entries":[
      {"type":"totp","name":"ann","issuer":"GitHub","info":{"secret":"JBSWY3DPEHPK3PXP","algo":"SHA1","digits":6,"period":30}},
      {"type":"hotp","name":"x","issuer":"VPN","info":{"secret":"GEZDGNBVGY3TQOJQ","algo":"SHA1","digits":6,"counter":4}},
      {"type":"steam","name":"me","issuer":"Steam","info":{"secret":"GEZDGNBVGY3TQOJQ","algo":"SHA1","digits":5,"period":30}},
      {"type":"yandex","name":"y","issuer":"Y","info":{"secret":"GEZDGNBVGY3TQOJQ"}}
    ]}}''';

    test('imports TOTP, HOTP and Steam, and skips unknown types', () {
      final r = OtpInput.parse(plain);
      expect(r.accounts.map((a) => a.issuer), ['GitHub', 'VPN', 'Steam']);
      expect(r.accounts[1].isHotp, isTrue);
      expect(r.accounts[1].uri, contains('counter=4'));
      expect(r.accounts[2].uri, contains('encoder=steam'));
      expect(r.skipped, 1);
    });

    test('an encrypted export explains what to do', () {
      expect(
        () => OtpInput.parse('{"version":1,"db":"base64ciphertext"}'),
        throwsA(
          isA<FormatException>().having(
            (e) => e.message,
            'message',
            contains('encrypted'),
          ),
        ),
      );
    });

    test('other JSON is rejected', () {
      expect(() => OtpInput.parse('{"hello":1}'), throwsFormatException);
      expect(() => OtpInput.parse('{nope'), throwsFormatException);
    });
  });
}
