import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/otp/base32.dart';

void main() {
  // RFC 4648 section 10 test vectors.
  const vectors = {
    '': '',
    'f': 'MY======',
    'fo': 'MZXQ====',
    'foo': 'MZXW6===',
    'foob': 'MZXW6YQ=',
    'fooba': 'MZXW6YTB',
    'foobar': 'MZXW6YTBOI======',
  };

  group('Base32.encode', () {
    vectors.forEach((plain, encoded) {
      test('encodes "$plain"', () {
        expect(Base32.encode(plain.codeUnits), encoded);
      });
    });
  });

  group('Base32.decode', () {
    vectors.forEach((plain, encoded) {
      test('decodes "$encoded"', () {
        expect(String.fromCharCodes(Base32.decode(encoded)), plain);
      });
    });

    test(
      'is case-insensitive and ignores spaces, dashes and missing padding',
      () {
        expect(String.fromCharCodes(Base32.decode('mzxw 6ytb-oi')), 'foobar');
      },
    );

    test('throws FormatException on invalid characters', () {
      expect(() => Base32.decode('MZXW1!'), throwsFormatException);
    });
  });
}
