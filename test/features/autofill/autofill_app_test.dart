import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/autofill/domain/autofill_request.dart';
import 'package:kavach/features/settings/view/settings_page.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';
import 'autofill_screen_test.dart' show FakeAutofill;

const pw = 'correct horse battery staple';

Future<void> real(WidgetTester t, [int rounds = 6]) async {
  for (var i = 0; i < rounds; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 40)),
    );
    await t.pump(const Duration(milliseconds: 50));
  }
}

Future<(FakeAutofill, VaultRepository)> start(
  WidgetTester t,
  AutofillRequest? r,
) async {
  t.view.physicalSize = const Size(390, 844);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await t.runAsync(() async {
    await repo.create(pw);
    await repo.upsert(
      entry(
        '1',
        'GitHub',
        username: 'ann',
        password: 'gh-pass',
        url: 'github.com',
      ),
    );
    repo.lock();
  });
  final fake = FakeAutofill()..request = r;
  await t.pumpWidget(
    KavachApp(
      services: AppServices(
        repository: repo,
        clipboardApi: FakeClipboardApi(),
        crypto: VaultCrypto(params: KdfParams.testOnly),
        clock: () => fixedNow,
        autofill: fake,
      ),
      brightness: Brightness.light,
    ),
  );
  await real(t);
  return (fake, repo);
}

Future<void> unlock(WidgetTester t) async {
  await t.enterText(
    find.descendant(
      of: find.byKey(const Key('unlock-password')),
      matching: find.byType(EditableText),
    ),
    pw,
  );
  await t.tap(find.byKey(const Key('unlock-submit')));
  await real(t);
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets(
    'a fill request explains itself on the unlock screen, then fills after unlock',
    (t) async {
      final (fake, _) = await start(
        t,
        const AutofillRequest(
          mode: AutofillMode.fill,
          packageName: 'com.android.chrome',
          certSha256: 'x',
          webDomain: 'github.com',
        ),
      );
      expect(find.text('Unlock to fill into github.com'), findsOneWidget);
      await unlock(t);
      expect(find.text('Fill into github.com'), findsOneWidget);
      await t.tap(find.byKey(const Key('af-match-1')));
      await real(t, 2);
      expect(fake.completed, [('ann', 'gh-pass')]);
      // Back to the normal app afterwards.
      expect(find.byKey(const Key('vault-search')), findsOneWidget);
    },
  );

  testWidgets('dismissing the notice cancels the request', (t) async {
    final (fake, _) = await start(
      t,
      const AutofillRequest(
        mode: AutofillMode.save,
        packageName: 'com.android.chrome',
        certSha256: 'x',
        webDomain: 'x.com',
        password: 'p',
      ),
    );
    expect(find.text('Unlock to save the login for x.com'), findsOneWidget);
    await t.tap(find.byKey(const Key('su-notification-close')));
    await real(t, 2);
    expect(fake.cancelled, 1);
    expect(find.byKey(const Key('autofill-notice')), findsNothing);
  });

  testWidgets('no request, no notice', (t) async {
    await start(t, null);
    expect(find.byKey(const Key('autofill-notice')), findsNothing);
  });

  testWidgets('settings show the autofill status and open Android settings', (
    t,
  ) async {
    final fake = FakeAutofill();
    final h = await Harness.create(autofill: fake);
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));
    await t.pump();
    expect(
      find.descendant(
        of: find.byKey(const Key('autofill-status')),
        matching: find.text('Off'),
      ),
      findsOneWidget,
    );
    await tapKey(t, 'autofill-open');
    expect(fake.opened, 1);
  });

  Future<FakeAutofill> settingsWith(WidgetTester t, bool? chromeOff) async {
    final fake = FakeAutofill()..chromeOff = chromeOff;
    final h = await Harness.create(autofill: fake);
    await h.pump(t, const SettingsPage(), size: const Size(1000, 2600));
    await t.pump();
    return fake;
  }

  testWidgets('warns when Chrome still uses its own autofill', (t) async {
    final fake = await settingsWith(t, true);
    expect(find.byKey(const Key('chrome-warning')), findsOneWidget);
    await t.tap(find.text('Open Chrome settings'));
    expect(fake.chromeOpened, 1);

    // The user fixes it in Chrome and comes back.
    fake.chromeOff = false;
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pump();
    await t.pump();
    expect(find.byKey(const Key('chrome-warning')), findsNothing);
  });

  testWidgets('no Chrome warning when it is set up or cannot be told', (
    t,
  ) async {
    await settingsWith(t, null);
    expect(find.byKey(const Key('chrome-warning')), findsNothing);
    expect(find.textContaining('In Chrome, also turn on'), findsOneWidget);
  });
}
