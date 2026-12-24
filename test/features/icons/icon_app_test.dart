import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/icons/icon_fetcher.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

// A 1x1 PNG.
final png = base64Decode(
  'iVBORw0KGgoAAAANSUhEUgAAAAEAAAABCAYAAAAfFcSJAAAADUlEQVR42mNk+M9QDwADhgGAWjR9awAAAABJRU5ErkJggg==',
);

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('the refresh button fetches icons again', (t) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = VaultRepository(
      store: InMemoryVaultStore(),
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await t.runAsync(() async {
      await repo.create('correct horse battery staple');
      await repo.upsert(entry('1', 'Example', url: 'https://example.com'));
      repo.lock();
    });
    var requests = 0;
    await t.pumpWidget(
      KavachApp(
        services: AppServices(
          repository: repo,
          clipboardApi: FakeClipboardApi(),
          iconFetcher: IconFetcher(
            client: MockClient((_) async {
              requests++;
              return http.Response.bytes(png, 200);
            }),
          ),
        ),
      ),
    );
    await settle(t);
    await typeInto(t, 'unlock-password', 'correct horse battery staple');
    await tapKey(t, 'unlock-submit');
    await settle(t);
    await tapKey(t, 'open-settings');
    await settle(t);
    expect(find.byKey(const Key('refresh-site-icons')), findsNothing);
    await tapKey(t, 'set-site-icons');
    await settle(t, rounds: 8);
    final before = requests;
    await tapKey(t, 'refresh-site-icons');
    await settle(t, rounds: 8);
    expect(requests, before + 1);
    // Let the confirmation toast finish.
    await t.pump(const Duration(seconds: 10));
  });

  testWidgets('turning the switch on gives existing entries their icon', (
    t,
  ) async {
    t.view.physicalSize = const Size(390, 844);
    t.view.devicePixelRatio = 1;
    addTearDown(t.view.reset);
    final repo = VaultRepository(
      store: InMemoryVaultStore(),
      crypto: VaultCrypto(params: KdfParams.testOnly),
    );
    await t.runAsync(() async {
      await repo.create('correct horse battery staple');
      await repo.upsert(entry('1', 'Example', url: 'https://example.com'));
      repo.lock();
    });
    await t.pumpWidget(
      KavachApp(
        services: AppServices(
          repository: repo,
          clipboardApi: FakeClipboardApi(),
          iconFetcher: IconFetcher(
            client: MockClient((_) async => http.Response.bytes(png, 200)),
          ),
        ),
      ),
    );
    await settle(t);
    await typeInto(t, 'unlock-password', 'correct horse battery staple');
    await tapKey(t, 'unlock-submit');
    await settle(t);
    expect(find.byType(Image), findsNothing);
    await tapKey(t, 'open-settings');
    await settle(t);
    await tapKey(t, 'set-site-icons');
    await settle(t, rounds: 8);
    await t.tap(find.text('Vault').last);
    await settle(t);
    expect(
      find.descendant(
        of: find.byKey(const Key('entry-1')),
        matching: find.byType(Image),
      ),
      findsOneWidget,
    );
  });
}
