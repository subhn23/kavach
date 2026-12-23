import 'dart:convert';

import 'package:flutter_bloc/flutter_bloc.dart';

import 'app_settings.dart';
import 'settings_store.dart';

class SettingsCubit extends Cubit<AppSettings> {
  SettingsCubit(this._store, {AppSettings initial = const AppSettings()})
    : super(initial);

  final SettingsStore _store;

  Future<void> load() async {
    try {
      final raw = await _store.read();
      if (raw == null) return;
      emit(AppSettings.fromJson(jsonDecode(raw) as Map<String, dynamic>));
    } catch (_) {
      emit(const AppSettings());
    }
  }

  /// Applies the change in memory first so the UI never waits on the disk.
  Future<void> update(AppSettings Function(AppSettings) change) async {
    final next = change(state).sanitised();
    emit(next);
    try {
      await _store.write(jsonEncode(next.toJson()));
    } catch (_) {
      // Keep the in-memory value; it will be saved on the next change.
    }
  }
}
