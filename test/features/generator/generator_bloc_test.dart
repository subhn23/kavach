import 'dart:math';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/password/password_generator.dart';
import 'package:kavach/features/generator/bloc/generator_bloc.dart';

void main() {
  GeneratorBloc build() => GeneratorBloc(PasswordGenerator(random: Random(1)));

  test('initial state is empty with default options', () {
    final bloc = build();
    expect(bloc.state.password, '');
    expect(bloc.state.options, const PasswordOptions());
    bloc.close();
  });

  blocTest<GeneratorBloc, GeneratorState>(
    'Generated produces a password of the configured length and entropy',
    build: build,
    act: (b) => b.add(const GeneratorEvent.generated()),
    verify: (b) {
      expect(b.state.password.length, 20);
      expect(b.state.entropyBits, greaterThan(100));
    },
  );

  blocTest<GeneratorBloc, GeneratorState>(
    'OptionsChanged regenerates with the new options',
    build: build,
    act: (b) => b.add(
      const GeneratorEvent.optionsChanged(
        PasswordOptions(length: 40, symbols: false),
      ),
    ),
    verify: (b) {
      expect(b.state.options.length, 40);
      expect(b.state.password.length, 40);
      expect(b.state.password, isNot(matches(RegExp(r'[^a-zA-Z0-9]'))));
    },
  );

  blocTest<GeneratorBloc, GeneratorState>(
    'invalid options surface an error instead of crashing',
    build: build,
    act: (b) => b.add(
      const GeneratorEvent.optionsChanged(
        PasswordOptions(
          lowercase: false,
          uppercase: false,
          digits: false,
          symbols: false,
        ),
      ),
    ),
    verify: (b) {
      expect(b.state.error, isNotNull);
      expect(b.state.password, '');
    },
  );

  blocTest<GeneratorBloc, GeneratorState>(
    'ModeChanged to passphrase generates words',
    build: build,
    act: (b) =>
        b.add(const GeneratorEvent.modeChanged(GeneratorMode.passphrase)),
    verify: (b) {
      expect(b.state.mode, GeneratorMode.passphrase);
      expect(b.state.password.split('-').length, 5);
    },
  );

  test(
    'passphrase options change the result and report real entropy',
    () async {
      final b = build()
        ..add(const GeneratorEvent.modeChanged(GeneratorMode.passphrase));
      b.add(
        const GeneratorEvent.passphraseOptionsChanged(
          PassphraseOptions(words: 7, separator: '.', capitalize: true),
        ),
      );
      await Future<void>.delayed(const Duration(milliseconds: 50));
      expect(b.state.password.split('.'), hasLength(7));
      expect(b.state.entropyBits, closeTo(7 * 12.92, 0.1));
      await b.close();
    },
  );

  test(
    'history keeps the last 10 passwords, newest first, no duplicates',
    () async {
      final b = build();
      for (var i = 0; i < 14; i++) {
        b.add(const GeneratorEvent.generated());
      }
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(b.state.history.length, 10);
      expect(b.state.history.toSet().length, 10);
      expect(b.state.history, isNot(contains(b.state.password)));
      await b.close();
    },
  );

  test('clearHistory empties the history', () async {
    final b = build()
      ..add(const GeneratorEvent.generated())
      ..add(const GeneratorEvent.generated());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(b.state.history, isNotEmpty);
    b.add(const GeneratorEvent.historyCleared());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(b.state.history, isEmpty);
    await b.close();
  });
}
