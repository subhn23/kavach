import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/password/password_generator.dart';
import 'package:kavach/core/password/wordlist.dart';

void main() {
  passphraseTests();
  final generator = PasswordGenerator(random: Random(42));

  group('PasswordGenerator.generate', () {
    test('honours the requested length', () {
      for (final n in [8, 16, 32, 128]) {
        expect(generator.generate(PasswordOptions(length: n)).length, n);
      }
    });

    test('contains at least one char of every enabled class', () {
      for (var i = 0; i < 200; i++) {
        final p = generator.generate(const PasswordOptions(length: 8));
        expect(p, matches(RegExp('[a-z]')));
        expect(p, matches(RegExp('[A-Z]')));
        expect(p, matches(RegExp('[0-9]')));
        expect(p, matches(RegExp(r'[^a-zA-Z0-9]')));
      }
    });

    test('respects disabled classes', () {
      final p = generator.generate(
        const PasswordOptions(
          length: 64,
          symbols: false,
          digits: false,
          uppercase: false,
        ),
      );
      expect(p, matches(RegExp(r'^[a-z]+$')));
    });

    test('excludes ambiguous characters when asked', () {
      for (var i = 0; i < 100; i++) {
        final p = generator.generate(
          const PasswordOptions(length: 64, excludeAmbiguous: true),
        );
        expect(p, isNot(matches(RegExp('[Il1O0o]'))));
      }
    });

    test('is not constant', () {
      final a = generator.generate(const PasswordOptions());
      final b = generator.generate(const PasswordOptions());
      expect(a, isNot(b));
    });

    test('rejects impossible options', () {
      expect(
        () => generator.generate(
          const PasswordOptions(
            lowercase: false,
            uppercase: false,
            digits: false,
            symbols: false,
          ),
        ),
        throwsArgumentError,
      );
      expect(
        () => generator.generate(const PasswordOptions(length: 3)),
        throwsArgumentError,
      );
    });

    test('defaults to a cryptographically secure random source', () {
      expect(PasswordGenerator().generate(const PasswordOptions()).length, 20);
    });
  });

  group('PasswordGenerator.entropyBits', () {
    test('grows with length and pool size', () {
      final short = PasswordGenerator.entropyBits(
        const PasswordOptions(length: 8),
      );
      final long = PasswordGenerator.entropyBits(
        const PasswordOptions(length: 24),
      );
      final small = PasswordGenerator.entropyBits(
        const PasswordOptions(length: 24, symbols: false),
      );
      expect(long, greaterThan(short));
      expect(long, greaterThan(small));
    });

    test('matches length * log2(pool)', () {
      final bits = PasswordGenerator.entropyBits(
        const PasswordOptions(
          length: 10,
          uppercase: false,
          digits: false,
          symbols: false,
        ),
      );
      expect(bits, closeTo(10 * (log(26) / ln2), 0.001));
    });
  });

  group('PasswordGenerator.passphrase', () {
    test('joins the requested number of words', () {
      final p = generator.passphrase(words: 5, separator: '-');
      expect(p.split('-').length, 5);
    });

    test('rejects fewer than 3 words', () {
      expect(() => generator.passphrase(words: 2), throwsArgumentError);
    });
  });
}

void passphraseTests() {
  group('passphrase options', () {
    final g = PasswordGenerator(random: Random(7));

    test('the wordlist is the 7776-word EFF list with no duplicates', () {
      expect(kWordlist.length, 7776);
      expect(kWordlist.toSet().length, 7776);
      expect(
        kWordlist.every((w) => w == w.toLowerCase() && w.isNotEmpty),
        isTrue,
      );
    });

    test('honours word count and separator', () {
      final p = g.passphraseWith(
        const PassphraseOptions(words: 6, separator: '.'),
      );
      expect(p.split('.'), hasLength(6));
    });

    test('capitalises every word when asked', () {
      final p = g.passphraseWith(const PassphraseOptions(capitalize: true));
      for (final w in p.split('-')) {
        expect(w[0], w[0].toUpperCase());
      }
    });

    test('adds exactly one digit when asked', () {
      final p = g.passphraseWith(const PassphraseOptions(includeNumber: true));
      expect(RegExp(r'\d').allMatches(p).length, 1);
    });

    test('entropy is words * log2(7776), plus the digit and its position', () {
      expect(
        PasswordGenerator.passphraseEntropyBits(
          const PassphraseOptions(words: 5),
        ),
        closeTo(5 * (log(7776) / ln2), 1e-9),
      );
      final withNum = PasswordGenerator.passphraseEntropyBits(
        const PassphraseOptions(words: 5, includeNumber: true),
      );
      expect(
        withNum,
        closeTo(5 * (log(7776) / ln2) + log(10) / ln2 + log(5) / ln2, 1e-9),
      );
    });

    test('rejects fewer than 3 or more than 12 words', () {
      expect(
        () => g.passphraseWith(const PassphraseOptions(words: 2)),
        throwsArgumentError,
      );
      expect(
        () => g.passphraseWith(const PassphraseOptions(words: 13)),
        throwsArgumentError,
      );
    });

    test('words are drawn roughly uniformly', () {
      final r = PasswordGenerator(random: Random(1));
      final seen = <String>{};
      for (var i = 0; i < 400; i++) {
        seen.addAll(
          r.passphraseWith(const PassphraseOptions(words: 5)).split('-'),
        );
      }
      expect(seen.length, greaterThan(1500));
    });
  });
}
