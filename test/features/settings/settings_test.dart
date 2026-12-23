import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/settings/app_settings.dart';
import 'package:kavach/features/settings/settings_cubit.dart';
import 'package:kavach/features/settings/settings_store.dart';

void main() {
  group('AppSettings', () {
    test('sensible secure defaults', () {
      const s = AppSettings();
      expect(s.autoLockMinutes, 5);
      expect(s.lockOnBackground, isTrue);
      expect(s.clipboardClearSeconds, 30);
      expect(s.hideNotificationNames, isTrue);
      expect(s.accentId, 'cobalt');
      expect(s.reminderDays, [14, 7, 1]);
    });

    test('JSON round-trips including a custom accent', () {
      const s = AppSettings(
        accentId: 'custom',
        customAccentHex: '#AA00FF',
        autoLockMinutes: 1,
        themeMode: ThemePreference.dark,
      );
      expect(AppSettings.fromJson(s.toJson()), s);
    });

    test('unknown or missing values fall back to defaults', () {
      final s = AppSettings.fromJson({
        'themeMode': 'nonsense',
        'autoLockMinutes': 'x',
      });
      expect(s, const AppSettings());
    });

    test('values are clamped to safe ranges', () {
      final s = AppSettings.fromJson({
        'autoLockMinutes': 99999,
        'clipboardClearSeconds': 1,
      }).sanitised();
      expect(s.autoLockMinutes, lessThanOrEqualTo(60));
      expect(s.clipboardClearSeconds, 5);
      expect(
        const AppSettings(clipboardClearSeconds: 0)
            .sanitised()
            .clipboardClearSeconds,
        0,
      );
    });

    test('accent seed resolves a preset or the custom colour', () {
      expect(
        const AppSettings(accentId: 'teal').accentSeed,
        const Color(0xFF00897B),
      );
      expect(
        const AppSettings(
          accentId: 'custom',
          customAccentHex: '#AA00FF',
        ).accentSeed,
        const Color(0xFFAA00FF),
      );
      expect(
        const AppSettings(
          accentId: 'custom',
          customAccentHex: 'zzz',
        ).accentSeed,
        const Color(0xFF0F62FE),
      );
      expect(
        const AppSettings(accentId: 'gone').accentSeed,
        const Color(0xFF0F62FE),
      );
    });
  });

  group('SettingsCubit', () {
    test('loads, updates and persists', () async {
      final store = InMemorySettingsStore();
      final c = SettingsCubit(store);
      await c.load();
      await c.update((s) => s.copyWith(autoLockMinutes: 15));
      expect(c.state.autoLockMinutes, 15);
      final c2 = SettingsCubit(store);
      await c2.load();
      expect(c2.state.autoLockMinutes, 15);
      await c.close();
      await c2.close();
    });

    test('a corrupt settings file yields defaults, not a crash', () async {
      final store = InMemorySettingsStore()..raw = '{not json';
      final c = SettingsCubit(store);
      await c.load();
      expect(c.state, const AppSettings());
      await c.close();
    });

    test('a failed save keeps the new value in memory', () async {
      final store = InMemorySettingsStore()..failWrites = true;
      final c = SettingsCubit(store);
      await c.update((s) => s.copyWith(autoLockMinutes: 2));
      expect(c.state.autoLockMinutes, 2);
      await c.close();
    });
  });
}
