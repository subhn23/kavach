import 'package:bloc_concurrency/bloc_concurrency.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:freezed_annotation/freezed_annotation.dart';

import '../data/vault_repository.dart';
import '../domain/password_audit.dart';
import '../domain/vault_entry.dart';
import '../domain/vault_query.dart';

part 'vault_bloc.freezed.dart';

enum VaultError { saveFailed }

@freezed
sealed class VaultEvent with _$VaultEvent {
  const factory VaultEvent.started() = _Started;
  const factory VaultEvent.saved(VaultEntry entry) = _Saved;
  const factory VaultEvent.savedMany(List<VaultEntry> entries) = _SavedMany;
  const factory VaultEvent.deleted(String id) = _Deleted;
  const factory VaultEvent.rotated(String id, String newPassword) = _Rotated;
  const factory VaultEvent.queryChanged(VaultQuery query) = _QueryChanged;
  const factory VaultEvent.errorDismissed() = _ErrorDismissed;
}

@freezed
abstract class VaultState with _$VaultState {
  const VaultState._();

  const factory VaultState({
    @Default(false) bool loaded,
    @Default(<VaultEntry>[]) List<VaultEntry> entries,
    @Default(VaultQuery()) VaultQuery query,
    DateTime? now,
    VaultError? error,
  }) = _VaultState;

  DateTime get _t => now ?? DateTime.now().toUtc();
  List<VaultEntry> get visible => query.apply(entries, _t);
  AuditReport get audit => PasswordAudit.run(entries, _t);
}

/// Entry list, search and CRUD. Persistence goes through [VaultRepository];
/// the in-memory list only changes after a write succeeds.
class VaultBloc extends Bloc<VaultEvent, VaultState> {
  VaultBloc(this.repository, {DateTime Function()? clock})
    : _clock = clock ?? (() => DateTime.now().toUtc()),
      super(const VaultState()) {
    on<_Started>((e, emit) => emit(_reload(state)));
    on<_Saved>((e, emit) => _write(emit, [e.entry]));
    on<_SavedMany>((e, emit) => _write(emit, e.entries));
    on<_Deleted>(_onDeleted, transformer: sequential());
    on<_Rotated>(_onRotated);
    on<_QueryChanged>((e, emit) => emit(state.copyWith(query: e.query)));
    on<_ErrorDismissed>((e, emit) => emit(state.copyWith(error: null)));
  }

  final VaultRepository repository;
  final DateTime Function() _clock;

  VaultState _reload(VaultState s) => s.copyWith(
    loaded: true,
    now: _clock(),
    entries: repository.isUnlocked ? repository.entries : const [],
    error: null,
  );

  Future<void> _write(Emitter<VaultState> emit, List<VaultEntry> items) async {
    try {
      await repository.upsertMany(items);
      emit(_reload(state));
    } catch (_) {
      emit(state.copyWith(error: VaultError.saveFailed));
    }
  }

  Future<void> _onDeleted(_Deleted e, Emitter<VaultState> emit) async {
    try {
      await repository.delete(e.id, at: _clock());
      emit(_reload(state));
    } catch (_) {
      emit(state.copyWith(error: VaultError.saveFailed));
    }
  }

  Future<void> _onRotated(_Rotated e, Emitter<VaultState> emit) async {
    final i = state.entries.indexWhere((x) => x.id == e.id);
    if (i < 0) return;
    await _write(emit, [
      state.entries[i].rotated(newPassword: e.newPassword, at: _clock()),
    ]);
  }
}
