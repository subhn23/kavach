import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/recovery/recovery_codes.dart';

void main() {
  group('RecoveryCodes.parse', () {
    test('splits on newlines, commas, spaces and trims blanks', () {
      final rc = RecoveryCodes.parse('abcd-1234\n  efgh-5678, ijkl-9012 \n\n');
      expect(rc.codes.map((c) => c.value), [
        'abcd-1234',
        'efgh-5678',
        'ijkl-9012',
      ]);
    });

    test('drops duplicates and keeps order', () {
      final rc = RecoveryCodes.parse('a1\nb2\na1');
      expect(rc.codes.map((c) => c.value), ['a1', 'b2']);
    });

    test('starts with every code unused', () {
      final rc = RecoveryCodes.parse('a1\nb2');
      expect(rc.remaining, 2);
      expect(rc.used, 0);
    });
  });

  group('RecoveryCodes.markUsed', () {
    test('marks one code and is immutable', () {
      final rc = RecoveryCodes.parse('a1\nb2\nc3');
      final next = rc.markUsed('b2');
      expect(next.remaining, 2);
      expect(next.used, 1);
      expect(rc.remaining, 3, reason: 'original untouched');
      expect(next.codes[1].used, isTrue);
    });

    test('is idempotent', () {
      final rc = RecoveryCodes.parse('a1\nb2').markUsed('a1').markUsed('a1');
      expect(rc.used, 1);
    });

    test('throws for an unknown code', () {
      expect(
        () => RecoveryCodes.parse('a1').markUsed('zz'),
        throwsArgumentError,
      );
    });
  });

  test('isLow flags when 2 or fewer codes remain', () {
    final rc = RecoveryCodes.parse('a\nb\nc\nd');
    expect(rc.isLow, isFalse);
    expect(rc.markUsed('a').markUsed('b').isLow, isTrue);
  });

  test('JSON round-trip preserves codes and used flags', () {
    final rc = RecoveryCodes.parse('a1\nb2').markUsed('a1');
    expect(RecoveryCodes.fromJson(rc.toJson()), rc);
  });

  test('export returns one remaining code per line', () {
    final rc = RecoveryCodes.parse('a1\nb2\nc3').markUsed('b2');
    expect(rc.exportRemaining(), 'a1\nc3');
  });
}
