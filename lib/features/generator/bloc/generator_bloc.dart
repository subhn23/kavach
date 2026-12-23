import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/password/password_generator.dart';

part 'generator_bloc.freezed.dart';

enum GeneratorMode { password, passphrase }

@freezed
sealed class GeneratorEvent with _$GeneratorEvent {
  const factory GeneratorEvent.generated() = _Generated;
  const factory GeneratorEvent.optionsChanged(PasswordOptions options) =
      _OptionsChanged;
  const factory GeneratorEvent.modeChanged(GeneratorMode mode) = _ModeChanged;
  const factory GeneratorEvent.passphraseOptionsChanged(
    PassphraseOptions options,
  ) = _PassphraseOptionsChanged;
  const factory GeneratorEvent.historyCleared() = _HistoryCleared;
}

@freezed
abstract class GeneratorState with _$GeneratorState {
  const factory GeneratorState({
    @Default(PasswordOptions()) PasswordOptions options,
    @Default(GeneratorMode.password) GeneratorMode mode,
    @Default(PassphraseOptions()) PassphraseOptions passphrase,

    /// Earlier results from this session only; never persisted.
    @Default(<String>[]) List<String> history,
    @Default('') String password,
    @Default(0) double entropyBits,
    String? error,
  }) = _GeneratorState;
}

class GeneratorBloc extends Bloc<GeneratorEvent, GeneratorState> {
  GeneratorBloc(this._generator) : super(const GeneratorState()) {
    on<GeneratorEvent>((event, emit) {
      switch (event) {
        case _Generated():
          emit(_run(state));
        case _OptionsChanged(:final options):
          emit(_run(state.copyWith(options: options)));
        case _ModeChanged(:final mode):
          emit(_run(state.copyWith(mode: mode)));
        case _PassphraseOptionsChanged(:final options):
          emit(_run(state.copyWith(passphrase: options)));
        case _HistoryCleared():
          emit(state.copyWith(history: const []));
      }
    });
  }

  final PasswordGenerator _generator;

  GeneratorState _run(GeneratorState s) {
    final next = _generate(s);
    final old = s.password;
    if (old.isEmpty || old == next.password || next.error != null) return next;
    final history = [old, ...s.history.where((h) => h != old)];
    return next.copyWith(history: history.take(10).toList());
  }

  GeneratorState _generate(GeneratorState s) {
    try {
      if (s.mode == GeneratorMode.passphrase) {
        return s.copyWith(
          password: _generator.passphraseWith(s.passphrase),
          entropyBits: PasswordGenerator.passphraseEntropyBits(s.passphrase),
          error: null,
        );
      }
      return s.copyWith(
        password: _generator.generate(s.options),
        entropyBits: PasswordGenerator.entropyBits(s.options),
        error: null,
      );
    } on ArgumentError catch (e) {
      return s.copyWith(
        password: '',
        entropyBits: 0,
        error: e.message.toString(),
      );
    }
  }
}
