import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/settings/settings_store.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../load_fonts.dart';
import '../support/harness.dart';

const _pw = 'correct horse battery staple';

class _Setup {
  _Setup(
    this.repo,
    this.services,
    this.screen,
    this.notifier,
    this.bio,
    this.settings,
  );
  final VaultRepository repo;
  final AppServices services;
  final FakeScreen screen;
  final FakeReminderNotifier notifier;
  final FakeBiometrics bio;
  final InMemorySettingsStore settings;
}

Future<_Setup> _setup({String? settingsJson, bool withEntry = false}) async {
  final repo = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await repo.create(_pw);
  if (withEntry) {
    await repo.upsert(
      entry(
        '1',
        'AWS',
        password: 'Different-Passw0rd-Entirely!',
        expiresAt: fixedNow.add(const Duration(days: 30)),
      ),
    );
  }
  repo.lock();
  final screen = FakeScreen();
  final notifier = FakeReminderNotifier();
  final bio = FakeBiometrics();
  final store = InMemorySettingsStore()..raw = settingsJson;
  final services = AppServices(
    repository: repo,
    clipboardApi: FakeClipboardApi(),
    settingsStore: store,
    notifier: notifier,
    crypto: VaultCrypto(params: KdfParams.testOnly),
    clock: () => fixedNow,
    newId: () => 'n1',
    biometrics: bio,
    screen: screen,
  );
  return _Setup(repo, services, screen, notifier, bio, store);
}

Future<void> _settle(WidgetTester t, {int rounds = 6}) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<void> _open(
  WidgetTester t,
  _Setup s, {
  Size size = const Size(1200, 800),
  Brightness? b = Brightness.light,
}) async {
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  await t.pumpWidget(KavachApp(services: s.services, brightness: b));
  await _settle(t);
}

Future<void> _unlock(WidgetTester t) async {
  await t.enterText(
    find.descendant(
      of: find.byKey(const Key('unlock-password')),
      matching: find.byType(EditableText),
    ),
    _pw,
  );
  await t.tap(find.byKey(const Key('unlock-submit')));
  await _settle(t);
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('the app opens locked and shows nothing from the vault', (
    t,
  ) async {
    final s = await _setup(withEntry: true);
    await _open(t, s);
    expect(find.text('Unlock Kavach'), findsOneWidget);
    expect(find.text('AWS'), findsNothing);
    expect(find.text('Generator'), findsNothing);
  });

  for (final size in [const Size(1200, 800), const Size(400, 800)]) {
    testWidgets('navigates every tab at ${size.width.toInt()}px', (t) async {
      final s = await _setup();
      await _open(t, s, size: size);
      await _unlock(t);
      expect(find.byKey(const Key('vault-empty')), findsOneWidget);

      for (final (label, marker) in [
        ('Authenticator', const Key('auth-empty')),
        ('Health', const Key('health-clean')),
      ]) {
        await t.tap(find.text(label).first);
        await t.pump(const Duration(milliseconds: 300));
        expect(find.byKey(marker), findsOneWidget, reason: label);
      }
      await t.tap(find.text('Generator').first);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Password generator'), findsOneWidget);
      await t.tap(find.text('Sync').first);
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('sync-unavailable')), findsOneWidget);
      await t.tap(find.byKey(const Key('open-settings')));
      await t.pump(const Duration(milliseconds: 300));
      expect(find.text('Appearance'), findsOneWidget);
      expect(t.takeException(), isNull);
    });
  }

  testWidgets(
    'the lock button returns to the unlock screen and drops the list',
    (t) async {
      final s = await _setup(withEntry: true);
      await _open(t, s);
      await _unlock(t);
      expect(find.text('AWS'), findsWidgets);
      await t.tap(find.byKey(const Key('lock')));
      await _settle(t);
      expect(find.text('Unlock Kavach'), findsOneWidget);
      expect(find.text('AWS'), findsNothing);
    },
  );

  testWidgets('"Use this password" opens a new entry with it filled in', (
    t,
  ) async {
    final s = await _setup();
    await _open(t, s);
    await _unlock(t);
    await t.tap(find.text('Generator').first);
    await t.pump(const Duration(milliseconds: 300));
    await tapKey(t, 'use-password');
    await t.pump(const Duration(milliseconds: 400));
    expect(find.byKey(const Key('editor-title')), findsOneWidget);
    final field = t.widget<EditableText>(
      find.descendant(
        of: find.byKey(const Key('editor-password')),
        matching: find.byType(EditableText),
      ),
    );
    expect(field.controller.text, isNotEmpty);
  });

  testWidgets('the vault locks itself after the idle time', (t) async {
    final s = await _setup(settingsJson: '{"autoLockMinutes":1}');
    await _open(t, s);
    await _unlock(t);
    await t.pump(const Duration(seconds: 50));
    expect(find.byKey(const Key('lock')), findsOneWidget);
    await t.pump(const Duration(seconds: 15));
    await _settle(t, rounds: 2);
    expect(find.text('Unlock Kavach'), findsOneWidget);
  });

  testWidgets('activity postpones the idle lock', (t) async {
    final s = await _setup(settingsJson: '{"autoLockMinutes":1}');
    await _open(t, s);
    await _unlock(t);
    await t.pump(const Duration(seconds: 50));
    await t.tapAt(const Offset(600, 700));
    await t.pump(const Duration(seconds: 50));
    expect(find.byKey(const Key('lock')), findsOneWidget);
    await t.pump(const Duration(seconds: 15));
    await _settle(t, rounds: 2);
    expect(find.text('Unlock Kavach'), findsOneWidget);
  });

  testWidgets('going to the background locks when that is enabled', (t) async {
    final s = await _setup();
    await _open(t, s);
    await _unlock(t);
    for (final st in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    // Frames are suspended while paused, so look again once resumed.
    for (final st in [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await _settle(t, rounds: 2);
    expect(find.text('Unlock Kavach'), findsOneWidget);
  });

  testWidgets('background lock can be turned off', (t) async {
    final s = await _setup(settingsJson: '{"lockOnBackground":false}');
    await _open(t, s);
    await _unlock(t);
    for (final st in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]) {
      t.binding.handleAppLifecycleStateChanged(st);
    }
    await _settle(t, rounds: 2);
    expect(find.byKey(const Key('lock')), findsOneWidget);
  });

  testWidgets('screen capture is blocked only while unlocked', (t) async {
    final s = await _setup();
    await _open(t, s);
    expect(s.screen.calls, isEmpty);
    await _unlock(t);
    expect(s.screen.calls, [true]);
    await t.tap(find.byKey(const Key('lock')));
    await _settle(t);
    expect(s.screen.calls, [true, false]);
  });

  testWidgets(
    'expiry reminders are scheduled after unlock and survive locking',
    (t) async {
      final s = await _setup(withEntry: true);
      await _open(t, s);
      expect(s.notifier.scheduled, isEmpty);
      await _unlock(t);
      expect(s.notifier.scheduled, isNotEmpty);
      final n = s.notifier.scheduled.length;
      await t.tap(find.byKey(const Key('lock')));
      await _settle(t);
      expect(s.notifier.scheduled.length, n);
    },
  );

  testWidgets('a due automatic backup runs after unlock', (t) async {
    final dir = (await t.runAsync(
      () => Directory.systemTemp.createTemp('kavach_auto'),
    ))!;
    addTearDown(() => dir.delete(recursive: true));
    final s = await _setup(
      settingsJson: '{"backupFolder":"${dir.path}","backupEveryDays":1}',
    );
    await _open(t, s);
    await _unlock(t);
    await _settle(t, rounds: 12);
    final files = (await t.runAsync(() => dir.list().toList()))!;
    expect(files.where((f) => f.path.endsWith('.kvch')), hasLength(1));
  });

  testWidgets('saved settings choose the theme and accent', (t) async {
    final s = await _setup(
      settingsJson: '{"themeMode":"dark","accentId":"teal"}',
    );
    await _open(t, s, b: null);
    final ctx = t.element(find.text('Unlock Kavach'));
    expect(SuTheme.of(ctx).background, SuColors.dark.background);
    expect(SuTheme.of(ctx).accent, isNot(SuColors.dark.accent));
  });

  testWidgets('biometric unlock appears when enabled and unlocks', (t) async {
    final s = await _setup();
    s.bio.stored = _pw;
    s.bio.refuse = true; // the automatic prompt is dismissed
    await _open(t, s);
    expect(find.byKey(const Key('unlock-biometric')), findsOneWidget);
    s.bio.refuse = false;
    await t.tap(find.byKey(const Key('unlock-biometric')));
    await _settle(t);
    expect(find.byKey(const Key('lock')), findsOneWidget);
  });

  testWidgets('no biometric button when it is not enabled', (t) async {
    final s = await _setup();
    await _open(t, s);
    expect(find.byKey(const Key('unlock-biometric')), findsNothing);
  });

  testWidgets('a custom accent reaches the unlock screen', (t) async {
    final s = await _setup();
    t.view.physicalSize = const Size(1200, 800);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    await t.pumpWidget(
      KavachApp(
        services: s.services,
        brightness: Brightness.light,
        accent: const Color(0xFFEF6C00),
      ),
    );
    await _settle(t);
    expect(find.text('Unlock Kavach'), findsOneWidget);
  });
}
