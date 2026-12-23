import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/session/domain/master_password_policy.dart';

void main() {
  group('check', () {
    test('accepts a long matching password', () {
      expect(
        MasterPasswordPolicy.check(
          'correct horse battery',
          'correct horse battery',
        ),
        isNull,
      );
    });

    test('rejects an empty password', () {
      expect(MasterPasswordPolicy.check('', ''), MasterPasswordIssue.tooShort);
    });

    test('rejects passwords shorter than the minimum', () {
      final short = 'a1B!' * 2; // 8 chars
      expect(
        MasterPasswordPolicy.check(short, short),
        MasterPasswordIssue.tooShort,
      );
      final edge = 'x' * (MasterPasswordPolicy.minLength - 1);
      expect(
        MasterPasswordPolicy.check(edge, edge),
        MasterPasswordIssue.tooShort,
      );
    });

    test('accepts exactly the minimum length when varied', () {
      const p = 'Abcdefgh1234';
      expect(p.length, MasterPasswordPolicy.minLength);
      expect(MasterPasswordPolicy.check(p, p), isNull);
    });

    test('rejects a mismatched confirmation', () {
      expect(
        MasterPasswordPolicy.check(
          'correct horse battery',
          'correct horse batterx',
        ),
        MasterPasswordIssue.mismatch,
      );
    });

    test('a short password is reported before a mismatch', () {
      expect(
        MasterPasswordPolicy.check('short', 'other'),
        MasterPasswordIssue.tooShort,
      );
    });

    test('counts characters, not UTF-16 units', () {
      final p = String.fromCharCodes(
        List.generate(MasterPasswordPolicy.minLength, (i) => 0x1F600 + i),
      );
      expect(MasterPasswordPolicy.check(p, p), isNull);
    });

    test('does not trim whitespace', () {
      expect(
        MasterPasswordPolicy.check(
          'correct horse battery ',
          'correct horse battery',
        ),
        MasterPasswordIssue.mismatch,
      );
    });

    test('rejects one repeated character even when long enough', () {
      final p = 'a' * 30;
      expect(MasterPasswordPolicy.check(p, p), MasterPasswordIssue.tooWeak);
    });
  });

  group('strength', () {
    test('empty is zero bits and level 0', () {
      final s = MasterPasswordPolicy.strength('');
      expect(s.bits, 0);
      expect(s.level, 0);
    });

    test('repeating characters do not add strength', () {
      final a = MasterPasswordPolicy.strength('abcdefgh');
      final b = MasterPasswordPolicy.strength('abcdefghabcdefghabcdefgh');
      expect(b.bits, a.bits);
    });

    test('more character classes and length mean more bits', () {
      final lower = MasterPasswordPolicy.strength('abcdefghijkl').bits;
      final mixed = MasterPasswordPolicy.strength('abcdEFGH1234').bits;
      final long = MasterPasswordPolicy.strength('abcdEFGH1234!@#\$wxyz').bits;
      expect(mixed, greaterThan(lower));
      expect(long, greaterThan(mixed));
    });

    test('levels rise monotonically with bits and span 0..4', () {
      var last = 0;
      for (var n = 1; n <= 30; n++) {
        final p = String.fromCharCodes(
          List.generate(n, (i) => 33 + (i * 7) % 90),
        );
        final s = MasterPasswordPolicy.strength(p);
        expect(s.level, inInclusiveRange(0, 4));
        expect(s.level, greaterThanOrEqualTo(last));
        last = s.level;
      }
      expect(
        MasterPasswordPolicy.strength('Tr0ub4dor&3-horse-staple-XQ').level,
        4,
      );
      expect(
        MasterPasswordPolicy.strength('password').level,
        lessThanOrEqualTo(1),
      );
    });

    test('labels match levels', () {
      expect(MasterPasswordPolicy.labels.length, 5);
    });
  });
}
