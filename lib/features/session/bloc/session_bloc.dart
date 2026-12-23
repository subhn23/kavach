import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../../../core/crypto/errors.dart';
import '../../vault/data/vault_repository.dart';
import '../domain/master_password_policy.dart';

part 'session_bloc.freezed.dart';

enum SessionStatus { checking, noVault, locked, unlocked }

enum SessionError {
  wrongPassword,
  weakPassword,
  corruptVault,
  alreadyExists,
  ioFailure,
}

@freezed
sealed class SessionEvent with _$SessionEvent {
  const factory SessionEvent.started() = _Started;
  const factory SessionEvent.createRequested(String password) = _Create;
  const factory SessionEvent.unlockRequested(String password) = _Unlock;
  const factory SessionEvent.restoreBackupRequested(String password) =
      _RestoreBackup;
  const factory SessionEvent.lockRequested({@Default(false) bool byUser}) =
      _Lock;
}

@freezed
abstract class SessionState with _$SessionState {
  const factory SessionState({
    @Default(SessionStatus.checking) SessionStatus status,
    @Default(false) bool busy,
    SessionError? error,
    @Default(0) int failedAttempts,

    /// True when the vault file is damaged but a previous copy exists.
    @Default(false) bool backupAvailable,

    /// The user pressed Lock, so do not prompt to unlock straight away.
    @Default(false) bool lockedByUser,
  }) = _SessionState;
}

/// Owns the vault's lock state. Key derivation is slow on purpose, so a
/// request sets [SessionState.busy] and further requests are ignored until it
/// finishes.
class SessionBloc extends Bloc<SessionEvent, SessionState> {
  SessionBloc(this.repository, {SessionState initial = const SessionState()})
    : super(initial) {
    on<_Started>(_onStarted);
    on<_Create>(_onCreate);
    on<_Unlock>(_onUnlock);
    on<_RestoreBackup>(_onRestore);
    on<_Lock>(_onLock);
  }

  final VaultRepository repository;

  Future<void> _onStarted(_Started e, Emitter<SessionState> emit) async {
    try {
      final exists = await repository.exists();
      emit(
        SessionState(
          status: exists ? SessionStatus.locked : SessionStatus.noVault,
        ),
      );
    } catch (_) {
      emit(
        const SessionState(
          status: SessionStatus.checking,
          error: SessionError.ioFailure,
        ),
      );
    }
  }

  Future<void> _onCreate(_Create e, Emitter<SessionState> emit) async {
    if (state.busy) return;
    if (MasterPasswordPolicy.check(e.password, e.password) != null) {
      emit(state.copyWith(error: SessionError.weakPassword));
      return;
    }
    emit(state.copyWith(busy: true, error: null));
    try {
      await repository.create(e.password);
      emit(const SessionState(status: SessionStatus.unlocked));
    } on VaultAlreadyExists {
      emit(
        const SessionState(
          status: SessionStatus.locked,
          error: SessionError.alreadyExists,
        ),
      );
    } catch (_) {
      emit(
        const SessionState(
          status: SessionStatus.noVault,
          error: SessionError.ioFailure,
        ),
      );
    }
  }

  Future<void> _onUnlock(_Unlock e, Emitter<SessionState> emit) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, error: null));
    try {
      await repository.unlock(e.password);
      emit(const SessionState(status: SessionStatus.unlocked));
    } on WrongPasswordOrCorruptVault {
      emit(
        SessionState(
          status: SessionStatus.locked,
          error: SessionError.wrongPassword,
          failedAttempts: state.failedAttempts + 1,
        ),
      );
    } on VaultException {
      emit(
        SessionState(
          status: SessionStatus.locked,
          error: SessionError.corruptVault,
          failedAttempts: state.failedAttempts,
          backupAvailable: await _hasBackup(),
        ),
      );
    } catch (_) {
      emit(
        SessionState(
          status: SessionStatus.locked,
          error: SessionError.ioFailure,
          failedAttempts: state.failedAttempts,
        ),
      );
    }
  }

  Future<bool> _hasBackup() async {
    try {
      return await repository.hasBackup();
    } catch (_) {
      return false;
    }
  }

  Future<void> _onRestore(_RestoreBackup e, Emitter<SessionState> emit) async {
    if (state.busy) return;
    emit(state.copyWith(busy: true, error: null));
    try {
      await repository.unlockFromBackup(e.password);
      emit(const SessionState(status: SessionStatus.unlocked));
    } on WrongPasswordOrCorruptVault {
      emit(
        SessionState(
          status: SessionStatus.locked,
          error: SessionError.wrongPassword,
          failedAttempts: state.failedAttempts + 1,
          backupAvailable: true,
        ),
      );
    } catch (_) {
      emit(
        SessionState(
          status: SessionStatus.locked,
          error: SessionError.corruptVault,
          failedAttempts: state.failedAttempts,
        ),
      );
    }
  }

  void _onLock(_Lock e, Emitter<SessionState> emit) {
    if (state.status != SessionStatus.unlocked) return;
    repository.lock();
    emit(SessionState(status: SessionStatus.locked, lockedByUser: e.byUser));
  }

  @override
  Future<void> close() {
    repository.lock();
    return super.close();
  }
}
