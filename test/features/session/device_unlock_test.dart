import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

const pw = 'correct horse battery staple';

class CountingBio extends FakeBiometrics {
  int prompts = 0;
  @override
  Future<String?> unlock() {
    prompts++;
    return super.unlock();
  }
}

/// A PIN check that stays on screen until [done] is completed.
class SlowBio extends CountingBio {
  final done = Completer<void>();
  @override
  Future<bool> enable(String password) async {
    activePrompt = done.future;
    await done.future;
    activePrompt = null;
    return super.enable(password);
  }
}

Future<void> unlockAndEnable(WidgetTester t, SlowBio bio) async {
  await start(t, bio);
  await typeInto(t, 'unlock-password', pw);
  await tapKey(t, 'unlock-enable-device');
  await tapKey(t, 'unlock-submit');
  await settle(t);
  // The PIN screen covers the app.
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(t);
}

void comeBack(WidgetTester t) {
  for (final s in [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
}

Future<void> start(WidgetTester t, CountingBio bio) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await t.runAsync(() async {
    await repo.create(pw);
    repo.lock();
  });
  await t.pumpWidget(
    KavachApp(
      services: AppServices(
        repository: repo,
        clipboardApi: FakeClipboardApi(),
        biometrics: bio,
      ),
    ),
  );
  await settle(t);
}

Future<void> away(WidgetTester t) async {
  for (final s in [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ]) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
  await settle(t);
}

final search = find.byKey(const Key('vault-search'));

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('asks for fingerprint or PIN straight away', (t) async {
    final bio = CountingBio()..stored = pw;
    await start(t, bio);
    expect(bio.prompts, 1);
    expect(search, findsOneWidget);
  });

  testWidgets('cancelling does not ask again until you come back', (t) async {
    final bio = CountingBio()
      ..stored = pw
      ..refuse = true;
    await start(t, bio);
    await settle(t);
    expect(bio.prompts, 1);
    bio.refuse = false;
    await away(t);
    expect(bio.prompts, 2);
    expect(search, findsOneWidget);
  });

  testWidgets('asks again after locking in the background', (t) async {
    final bio = CountingBio()..stored = pw;
    await start(t, bio);
    await away(t);
    expect(bio.prompts, 2);
    expect(search, findsOneWidget);
  });

  testWidgets('the lock button stays locked', (t) async {
    final bio = CountingBio()..stored = pw;
    await start(t, bio);
    await tapKey(t, 'lock');
    await settle(t);
    expect(bio.prompts, 1);
    await tapKey(t, 'unlock-biometric');
    await settle(t);
    expect(search, findsOneWidget);
  });

  testWidgets('can be turned on while unlocking with the password', (t) async {
    final bio = CountingBio();
    await start(t, bio);
    await typeInto(t, 'unlock-password', pw);
    await tapKey(t, 'unlock-enable-device');
    await tapKey(t, 'unlock-submit');
    await settle(t);
    expect(bio.stored, pw);
  });

  testWidgets('the PIN screen does not lock the vault', (t) async {
    final bio = SlowBio();
    await unlockAndEnable(t, bio);
    comeBack(t);
    bio.done.complete();
    await t.pump(const Duration(seconds: 2));
    await settle(t);
    expect(search, findsOneWidget);
    expect(bio.stored, pw);
    expect(bio.prompts, 0);
  });

  testWidgets('leaving the app during the check still locks', (t) async {
    final bio = SlowBio();
    await unlockAndEnable(t, bio);
    bio.refuse = true; // so the unlock screen stays put
    bio.done.complete();
    await t.pump(const Duration(seconds: 2));
    comeBack(t);
    await settle(t);
    expect(find.byKey(const Key('unlock-submit')), findsOneWidget);
  });

  testWidgets('a wrong password is never stored', (t) async {
    final bio = CountingBio();
    await start(t, bio);
    await typeInto(t, 'unlock-password', 'not the password');
    await tapKey(t, 'unlock-enable-device');
    await tapKey(t, 'unlock-submit');
    await settle(t);
    expect(bio.stored, isNull);
  });
}
