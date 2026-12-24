import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/authenticator/view/authenticator_page.dart';
import 'package:kavach/core/password/password_generator.dart';
import 'package:kavach/features/generator/bloc/generator_bloc.dart';
import 'package:kavach/features/generator/view/generator_page.dart';
import 'package:kavach/features/sync/sync_cubit.dart';
import 'package:kavach/features/sync/identity.dart';
import 'package:kavach/features/health/view/health_page.dart';
import 'package:kavach/features/session/bloc/session_bloc.dart';
import 'package:kavach/features/session/view/create_vault_page.dart';
import 'package:kavach/features/session/view/unlock_page.dart';
import 'package:kavach/features/settings/view/settings_page.dart';
import 'package:kavach/features/sync/view/sync_page.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/view/vault_page.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../features/sync/sync_page_test.dart' show FakeEngine;
import '../load_fonts.dart';
import '../support/harness.dart';

final _pages = <String, Widget Function()>{
  'vault': () => const VaultPage(),
  'vault detail': () => const VaultPage(initialSelectedId: 'a'),
  'authenticator': () => const AuthenticatorPage(),
  'health': () => const HealthPage(),
  'generator': () => const GeneratorPage(),
  'settings': () => const SettingsPage(),
  'sync': () => const SyncPage(),
};

final _session = <String, Widget Function()>{
  'unlock': () => const UnlockPage(),
  'create vault': () => const CreateVaultPage(),
};

/// Dialogs and editors, as (page to start on, key of the control to tap).
const _flows = <String, (String, String)>{
  'new entry editor': ('vault', 'new-entry'),
  'edit entry editor': ('vault detail', 'edit-entry'),
  'rotate dialog': ('vault detail', 'rotate-entry'),
  'add authenticator dialog': ('authenticator', 'auth-add'),
  'change password dialog': ('settings', 'change-password'),
};

const _phone = Size(390, 844);

Future<void> _pumpPage(
  WidgetTester t,
  String name,
  Brightness b,
  Size size,
) async {
  final flow = _flows[name];
  if (flow != null) {
    await _pumpPage(t, flow.$1, b, size);
    final target = find.byKey(Key(flow.$2));
    if (target.evaluate().isEmpty) {
      // Below the fold of a lazy list, as happens with large text.
      await t.scrollUntilVisible(
        target,
        200,
        scrollable: find
            .ancestor(
              of: find.byKey(const Key('edit-entry')),
              matching: find.byType(Scrollable),
            )
            .first,
      );
    }
    await tapKey(t, flow.$2);
    await settle(t);
    return;
  }
  final page = _pages[name];
  if (page != null) {
    final h = (await t.runAsync(
      () => Harness.create(
        entries: [
          entry(
            'a',
            'Example',
            username: 'someone@example.com',
            password: 'abc123',
            url: 'https://example.com',
            tags: ['work'],
            favorite: true,
            expiresAt: fixedNow,
            totpUri: 'otpauth://totp/Example?secret=JBSWY3DPEHPK3PXP',
          ),
        ],
      ),
    ))!;
    final generator = GeneratorBloc(PasswordGenerator(random: Random(7)))
      ..add(const GeneratorEvent.generated());
    final engine = FakeEngine();
    engine.me = await t.runAsync(() => DeviceIdentity.generate('Laptop'));
    final sync = SyncCubit(engine);
    addTearDown(generator.close);
    addTearDown(sync.close);
    await h.pump(
      t,
      MultiBlocProvider(
        providers: [
          BlocProvider.value(value: generator),
          BlocProvider.value(value: sync),
        ],
        child: page(),
      ),
      size: size,
      brightness: b,
    );
    await settle(t);
    return;
  }
  t.view.physicalSize = size;
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final bloc = SessionBloc(
    VaultRepository(
      store: InMemoryVaultStore(),
      crypto: VaultCrypto(params: KdfParams.testOnly),
    ),
    initial: const SessionState(status: SessionStatus.locked),
  );
  addTearDown(bloc.close);
  await t.pumpWidget(
    SuApp(
      brightness: b,
      home: BlocProvider.value(value: bloc, child: _session[name]!()),
    ),
  );
  await t.pump();
}

void main() {
  setUpAll(loadKavachFonts);

  for (final name in [..._pages.keys, ..._session.keys, ..._flows.keys]) {
    for (final b in Brightness.values) {
      testWidgets('$name ${b.name}: labels, tap targets, contrast', (t) async {
        final handle = t.ensureSemantics();
        await _pumpPage(t, name, b, _phone);
        final problems = <String>[];
        Future<void> check(AccessibilityGuideline g) async {
          final r = await g.evaluate(t);
          if (!r.passed) problems.add('${g.description}\n${r.reason}');
        }

        await check(labeledTapTargetGuideline);
        await check(androidTapTargetGuideline);
        // Sharper rendering: at 1x the contrast check samples anti-aliasing.
        t.view.physicalSize = _phone * 3;
        t.view.devicePixelRatio = 3;
        await t.pump();
        await check(textContrastGuideline);
        handle.dispose();
        expect(problems, isEmpty, reason: problems.join('\n'));
      });
    }

    for (final size in [_phone, const Size(1280, 900)]) {
      testWidgets('$name fits at 200% text, ${size.width.toInt()} px', (
        t,
      ) async {
        t.platformDispatcher.textScaleFactorTestValue = 2;
        addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
        await _pumpPage(t, name, Brightness.light, size);
        expect(t.takeException(), isNull);
      });
    }
  }
}
