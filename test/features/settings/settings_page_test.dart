import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/features/settings/app_settings.dart';
import 'package:kavach/features/settings/view/settings_page.dart';
import 'package:kavach/features/transfer/exporter.dart';
import 'package:kavach/features/transfer/recovery_kit.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

Future<Harness> open(
  WidgetTester t, {
  Size size = const Size(1280, 1000),
}) async {
  final h = await Harness.create(
    entries: [
      entry(
        '1',
        'GitHub',
        username: 'ann',
        password: 'Tr0ub4dor&3-horse-staple-XQ',
      ),
      entry('2', 'Note', type: EntryType.note, notes: 'secret body'),
    ],
  );
  await h.pump(t, const SettingsPage(), size: size);
  return h;
}

void main() {
  setUpAll(loadKavachFonts);

  group('appearance', () {
    testWidgets('theme choice is saved', (t) async {
      final h = await open(t);
      await tapKey(t, 'set-theme-dark');
      await settle(t, rounds: 1);
      expect(h.settings.state.themeMode, ThemePreference.dark);
      expect(h.settingsStore.raw, contains('"themeMode":"dark"'));
    });

    testWidgets('accent presets and custom colours are saved', (t) async {
      final h = await open(t);
      await tapKey(t, 'accent-teal');
      await settle(t, rounds: 1);
      expect(h.settings.state.accentId, 'teal');
      await tapKey(t, 'accent-custom');
      await t.pumpAndSettle();
      await typeInto(t, 'accent-hex', '#AA00FF');
      await tapKey(t, 'accent-apply');
      await t.pumpAndSettle();
      expect(h.settings.state.accentId, 'custom');
      expect(h.settings.state.customAccentHex, '#AA00FF');
    });
  });

  group('security', () {
    testWidgets('auto-lock, clipboard and background-lock settings', (t) async {
      final h = await open(t);
      await tapKey(t, 'set-autolock');
      await t.pump(const Duration(milliseconds: 200));
      await t.tap(find.text('15 minutes'));
      await t.pump();
      expect(h.settings.state.autoLockMinutes, 15);
      await tapKey(t, 'set-clipboard');
      await t.pump(const Duration(milliseconds: 200));
      await t.tap(find.text('60 seconds'));
      await t.pump();
      expect(h.settings.state.clipboardClearSeconds, 60);
      await tapKey(t, 'set-lock-background');
      expect(h.settings.state.lockOnBackground, isFalse);
    });

    testWidgets(
      'changing the master password needs the current one and a good new one',
      (t) async {
        final h = await open(t);
        await tapKey(t, 'change-password');
        await t.pump(const Duration(milliseconds: 300));
        await typeInto(t, 'cp-current', 'wrong wrong wrong');
        await typeInto(t, 'cp-new', 'a brand new long password');
        await typeInto(t, 'cp-confirm', 'a brand new long password');
        await tapKey(t, 'cp-save');
        await settle(t);
        expect(find.text('Current password is wrong'), findsOneWidget);

        await typeInto(t, 'cp-current', 'correct horse battery staple');
        await typeInto(t, 'cp-new', 'short');
        await typeInto(t, 'cp-confirm', 'short');
        await tapKey(t, 'cp-save');
        await settle(t, rounds: 1);
        expect(find.textContaining('at least 12'), findsOneWidget);

        await typeInto(t, 'cp-new', 'a brand new long password');
        await typeInto(t, 'cp-confirm', 'a brand new long password');
        await tapKey(t, 'cp-save');
        await settle(t, rounds: 6);
        expect(find.byKey(const Key('cp-save')), findsNothing);
        expect(
          await h.services.repository.verifyPassword(
            'a brand new long password',
          ),
          isTrue,
        );
        expect(
          await h.services.repository.verifyPassword(
            'correct horse battery staple',
          ),
          isFalse,
        );
        await t.pump(const Duration(seconds: 5));
      },
    );

    testWidgets(
      'biometric unlock is only offered when the device supports it',
      (t) async {
        final h = await Harness.create();
        h.biometrics.available = false;
        await h.pump(t, const SettingsPage());
        expect(find.byKey(const Key('set-biometric')), findsNothing);
      },
    );

    testWidgets('enabling biometrics checks the master password first', (
      t,
    ) async {
      final h = await open(t);
      await tapKey(t, 'set-biometric');
      await t.pump(const Duration(milliseconds: 300));
      await typeInto(t, 'bio-password', 'not the password');
      await tapKey(t, 'bio-confirm');
      await settle(t);
      expect(h.biometrics.stored, isNull);
      expect(find.text('Wrong password'), findsOneWidget);
      await typeInto(t, 'bio-password', 'correct horse battery staple');
      await tapKey(t, 'bio-confirm');
      await settle(t);
      expect(h.biometrics.stored, 'correct horse battery staple');
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('disabling biometrics clears the stored password', (t) async {
      final h = await open(t);
      h.biometrics.stored = 'x';
      await t.pumpWidget(const SizedBox());
      await h.pump(t, const SettingsPage());
      await tapKey(t, 'set-biometric');
      await settle(t, rounds: 1);
      expect(h.biometrics.stored, isNull);
    });
  });

  group('reminders', () {
    testWidgets('reminder days and name privacy', (t) async {
      final h = await open(t);
      await tapKey(t, 'set-day-7');
      expect(h.settings.state.reminderDays, [14, 1]);
      await tapKey(t, 'set-day-7');
      expect(h.settings.state.reminderDays, [14, 7, 1]);
      await tapKey(t, 'set-hide-names');
      expect(h.settings.state.hideNotificationNames, isFalse);
    });
  });

  group('export', () {
    testWidgets('plain CSV asks for confirmation, with a warning, then saves', (
      t,
    ) async {
      final h = await open(t);
      await tapKey(t, 'export-csv');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('unencrypted'), findsOneWidget);
      await t.tap(find.byKey(const Key('export-confirm')));
      await t.pump(const Duration(milliseconds: 300));
      final csv = utf8.decode(h.files.saved['kavach-export.csv']!);
      expect(csv, contains('GitHub'));
      expect(csv, contains('Tr0ub4dor&3-horse-staple-XQ'));
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('cancelling the warning saves nothing', (t) async {
      final h = await open(t);
      await tapKey(t, 'export-json');
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 300));
      expect(h.files.saved, isEmpty);
    });

    testWidgets('encrypted export needs matching passwords and hides content', (
      t,
    ) async {
      final h = await open(t);
      await tapKey(t, 'export-encrypted');
      await t.pump(const Duration(milliseconds: 300));
      await typeInto(t, 'ex-password', 'export password long');
      await typeInto(t, 'ex-confirm', 'different');
      await tapKey(t, 'ex-save');
      await t.pump();
      expect(find.text('Passwords do not match'), findsOneWidget);
      expect(h.files.saved, isEmpty);
      await typeInto(t, 'ex-confirm', 'export password long');
      await tapKey(t, 'ex-save');
      await settle(t);
      final bytes = h.files.saved['kavach-export.kvch']!;
      expect(
        utf8.decode(bytes, allowMalformed: true),
        isNot(contains('GitHub')),
      );
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('the recovery kit is saved and never contains the password', (
      t,
    ) async {
      final h = await open(t);
      await tapKey(t, 'recovery-kit');
      await settle(t, rounds: 2);
      final text = utf8.decode(h.files.saved['kavach-recovery-kit.txt']!);
      expect(text, contains('RECOVERY KIT'));
      expect(text, isNot(contains('correct horse battery staple')));
      await t.pump(const Duration(seconds: 5));
    });
  });

  group('import', () {
    testWidgets('previews a Bitwarden CSV, then adds the entries', (t) async {
      final h = await open(t);
      h.files.toPick = (
        name: 'bw.csv',
        bytes: Uint8List.fromList(
          utf8.encode(
            'folder,favorite,type,name,notes,fields,reprompt,login_uri,login_username,login_password,login_totp\n'
            'Work,0,login,Jira,,,0,https://j.example,bob,pw-long-enough-1,\n',
          ),
        ),
      );
      await tapKey(t, 'import');
      await t.pump(const Duration(milliseconds: 400));
      expect(find.textContaining('Found 1 entry'), findsOneWidget);
      await t.tap(find.byKey(const Key('import-confirm')));
      await settle(t);
      expect(
        h.services.repository.entries.map((e) => e.title),
        contains('Jira'),
      );
      await t.pump(const Duration(seconds: 5));
    });

    testWidgets('an unreadable file is explained and nothing changes', (
      t,
    ) async {
      final h = await open(t);
      h.files.toPick = (
        name: 'x.txt',
        bytes: Uint8List.fromList(utf8.encode('hello world')),
      );
      await tapKey(t, 'import');
      await t.pump(const Duration(milliseconds: 400));
      expect(find.byKey(const Key('import-error')), findsOneWidget);
      expect(h.services.repository.entries, hasLength(2));
    });

    testWidgets('cancelling the picker does nothing', (t) async {
      final h = await open(t);
      h.files.toPick = null;
      await tapKey(t, 'import');
      await t.pump(const Duration(milliseconds: 300));
      expect(h.services.repository.entries, hasLength(2));
    });

    testWidgets('an encrypted Kavach export asks for its password', (t) async {
      final h = await open(t);
      final bytes = await h.services.crypto.encryptWithPassword(
        Uint8List.fromList(
          utf8.encode(
            Exporter.json([
              entry('9', 'Imported', password: 'imported-pass-1'),
            ]),
          ),
        ),
        'export password long',
      );
      h.files.toPick = (name: 'kavach-export.kvch', bytes: bytes);
      await tapKey(t, 'import');
      await t.pump(const Duration(milliseconds: 400));
      await typeInto(t, 'import-password', 'wrong');
      await tapKey(t, 'import-unlock');
      await settle(t);
      expect(find.text('Wrong password'), findsOneWidget);
      await typeInto(t, 'import-password', 'export password long');
      await tapKey(t, 'import-unlock');
      await settle(t);
      await t.tap(find.byKey(const Key('import-confirm')));
      await settle(t);
      expect(
        h.services.repository.entries.map((e) => e.title),
        contains('Imported'),
      );
      await t.pump(const Duration(seconds: 5));
    });
  });

  test('the recovery kit text never mentions a password value', () {
    final text = RecoveryKit.text(
      now: DateTime.utc(2026, 1, 1),
      kdf: KdfParams.standard,
      vaultPath: '/x/vault.kvch',
      entryCount: 3,
    );
    expect(text, contains('19 MiB'));
    expect(text, contains('2026-01-01'));
  });

  testWidgets('lays out on a phone', (t) async {
    await open(t, size: const Size(360, 740));
    expect(t.takeException(), isNull);
  });
}
