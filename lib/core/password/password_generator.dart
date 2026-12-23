import 'dart:math';

import 'package:equatable/equatable.dart';

import 'wordlist.dart';

class PasswordOptions extends Equatable {
  const PasswordOptions({
    this.length = 20,
    this.lowercase = true,
    this.uppercase = true,
    this.digits = true,
    this.symbols = true,
    this.excludeAmbiguous = false,
  });

  final int length;
  final bool lowercase;
  final bool uppercase;
  final bool digits;
  final bool symbols;
  final bool excludeAmbiguous;

  PasswordOptions copyWith({
    int? length,
    bool? lowercase,
    bool? uppercase,
    bool? digits,
    bool? symbols,
    bool? excludeAmbiguous,
  }) => PasswordOptions(
    length: length ?? this.length,
    lowercase: lowercase ?? this.lowercase,
    uppercase: uppercase ?? this.uppercase,
    digits: digits ?? this.digits,
    symbols: symbols ?? this.symbols,
    excludeAmbiguous: excludeAmbiguous ?? this.excludeAmbiguous,
  );

  @override
  List<Object?> get props => [
    length,
    lowercase,
    uppercase,
    digits,
    symbols,
    excludeAmbiguous,
  ];
}

class PassphraseOptions extends Equatable {
  const PassphraseOptions({
    this.words = 5,
    this.separator = '-',
    this.capitalize = false,
    this.includeNumber = false,
  });

  final int words;
  final String separator;
  final bool capitalize;
  final bool includeNumber;

  PassphraseOptions copyWith({
    int? words,
    String? separator,
    bool? capitalize,
    bool? includeNumber,
  }) => PassphraseOptions(
    words: words ?? this.words,
    separator: separator ?? this.separator,
    capitalize: capitalize ?? this.capitalize,
    includeNumber: includeNumber ?? this.includeNumber,
  );

  @override
  List<Object?> get props => [words, separator, capitalize, includeNumber];
}

class PasswordGenerator {
  /// Uses [Random.secure] unless a [random] is injected (tests only).
  PasswordGenerator({Random? random}) : _random = random ?? Random.secure();

  final Random _random;

  static const _lower = 'abcdefghijklmnopqrstuvwxyz';
  static const _upper = 'ABCDEFGHIJKLMNOPQRSTUVWXYZ';
  static const _digits = '0123456789';
  static const _symbols = r'!@#$%^&*()-_=+[]{};:,.?/~';
  static const _ambiguous = 'Il1O0o';

  static List<String> _classes(PasswordOptions o) {
    String clean(String s) => o.excludeAmbiguous
        ? s.split('').where((c) => !_ambiguous.contains(c)).join()
        : s;
    return [
      if (o.lowercase) clean(_lower),
      if (o.uppercase) clean(_upper),
      if (o.digits) clean(_digits),
      if (o.symbols) clean(_symbols),
    ];
  }

  static double entropyBits(PasswordOptions o) {
    final pool = _classes(o).join().length;
    return o.length * (log(pool) / ln2);
  }

  String generate(PasswordOptions o) {
    final classes = _classes(o);
    if (classes.isEmpty) {
      throw ArgumentError('Enable at least one character class');
    }
    if (o.length < classes.length || o.length < 4) {
      throw ArgumentError.value(o.length, 'length', 'too short');
    }
    final pool = classes.join();
    // One guaranteed char per class, rest from the full pool, then shuffle.
    final chars = <String>[
      for (final c in classes) c[_random.nextInt(c.length)],
      for (var i = classes.length; i < o.length; i++)
        pool[_random.nextInt(pool.length)],
    ];
    for (var i = chars.length - 1; i > 0; i--) {
      final j = _random.nextInt(i + 1);
      final tmp = chars[i];
      chars[i] = chars[j];
      chars[j] = tmp;
    }
    return chars.join();
  }

  static double passphraseEntropyBits(PassphraseOptions o) {
    var bits = o.words * (log(kWordlist.length) / ln2);
    if (o.includeNumber) bits += log(10) / ln2 + log(o.words) / ln2;
    return bits;
  }

  String passphraseWith(PassphraseOptions o) {
    if (o.words < 3 || o.words > 12) {
      throw ArgumentError.value(o.words, 'words', 'must be 3 to 12');
    }
    final list = List.generate(
      o.words,
      (_) => kWordlist[_random.nextInt(kWordlist.length)],
    );
    if (o.includeNumber) {
      list[_random.nextInt(list.length)] += '${_random.nextInt(10)}';
    }
    return [
      for (final w in list)
        o.capitalize ? w[0].toUpperCase() + w.substring(1) : w,
    ].join(o.separator);
  }

  String passphrase({int words = 5, String separator = '-'}) {
    if (words < 3) throw ArgumentError.value(words, 'words', 'min 3');
    return List.generate(
      words,
      (_) => kWordlist[_random.nextInt(kWordlist.length)],
    ).join(separator);
  }
}
