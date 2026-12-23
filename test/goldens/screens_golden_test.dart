@Tags(['golden'])
library;

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/authenticator/view/authenticator_page.dart';
import 'package:kavach/features/health/view/health_page.dart';
import 'package:kavach/features/session/bloc/session_bloc.dart';
import 'package:kavach/features/session/view/unlock_page.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/view/vault_page.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../load_fonts.dart';
import '../support/harness.dart';

const _uri = 'otpauth://totp/GitHub:ann?secret=JBSWY3DPEHPK3PXP&issuer=GitHub';

List<VaultEntry> _entries() => [
  entry(
    '1',
    'GitHub',
    username: 'ann@example.com',
    password: 'Tr0ub4dor&3-horse-staple-XQ',
    totpUri: _uri,
    tags: const ['work'],
  ),
  entry(
    '2',
    'AWS root',
    username: 'root',
    password: 'password',
    expiresAt: fixedNow.add(const Duration(days: 4)),
  ),
  entry(
    '3',
    'Bank',
    username: 'ann',
    password: 'password',
    expiresAt: fixedNow.subtract(const Duration(days: 3)),
  ),
  entry('4', 'Home Wi-Fi', password: 'correct-horse-battery-1'),
];

void main() {
  setUpAll(loadKavachFonts);

  for (final b in Brightness.values) {
    for (final (label, size) in [
      ('phone', const Size(390, 844)),
      ('desktop', const Size(1280, 800)),
    ]) {
      testWidgets('vault ${b.name} $label', (t) async {
        final h = await Harness.create(entries: _entries());
        await h.pump(t, const VaultPage(), size: size, brightness: b);
        await expectLater(
          find.byType(VaultPage),
          matchesGoldenFile('vault_${b.name}_$label.png'),
        );
      });
    }

    testWidgets('authenticator ${b.name}', (t) async {
      final h = await Harness.create(entries: _entries());
      await h.pump(
        t,
        const AuthenticatorPage(),
        size: const Size(390, 844),
        brightness: b,
      );
      await expectLater(
        find.byType(AuthenticatorPage),
        matchesGoldenFile('authenticator_${b.name}.png'),
      );
    });

    testWidgets('health ${b.name}', (t) async {
      final h = await Harness.create(entries: _entries());
      await h.pump(
        t,
        const HealthPage(),
        size: const Size(390, 844),
        brightness: b,
      );
      await expectLater(
        find.byType(HealthPage),
        matchesGoldenFile('health_${b.name}.png'),
      );
    });

    testWidgets('unlock ${b.name}', (t) async {
      t.view.physicalSize = const Size(390, 844);
      t.view.devicePixelRatio = 1;
      addTearDown(t.view.reset);
      final repo = VaultRepository(
        store: InMemoryVaultStore(),
        crypto: VaultCrypto(params: KdfParams.testOnly),
      );
      final bloc = SessionBloc(
        repo,
        initial: const SessionState(status: SessionStatus.locked),
      );
      addTearDown(bloc.close);
      await t.pumpWidget(
        SuApp(
          brightness: b,
          home: BlocProvider.value(value: bloc, child: const UnlockPage()),
        ),
      );
      await t.pump();
      await expectLater(
        find.byType(UnlockPage),
        matchesGoldenFile('unlock_${b.name}.png'),
      );
    });
  }
}
