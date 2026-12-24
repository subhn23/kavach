import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/app/services.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/browser/browser_server.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

class FakeConnection implements BrowserConnection {
  BrowserHandler? handler;
  @override
  Future<void> start(BrowserHandler h) async => handler = h;
  @override
  Future<void> stop() async => handler = null;
}

const _pw = 'correct horse battery staple';
const _pair = {'type': 'pair', 'name': 'Chrome', 'code': '482913'};

Future<(FakeConnection, VaultRepository)> open(WidgetTester t) async {
  t.view.physicalSize = const Size(1000, 2600);
  t.view.devicePixelRatio = 1;
  addTearDown(t.view.reset);
  final repo = VaultRepository(
    store: InMemoryVaultStore(),
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await t.runAsync(() async {
    await repo.create(_pw);
    repo.lock();
  });
  final connection = FakeConnection();
  await t.pumpWidget(
    KavachApp(
      services: AppServices(
        repository: repo,
        clipboardApi: FakeClipboardApi(),
        crypto: VaultCrypto(params: KdfParams.testOnly),
        browser: connection,
      ),
    ),
  );
  await settle(t);
  await typeInto(t, 'unlock-password', _pw);
  await tapKey(t, 'unlock-submit');
  await settle(t);
  await tapKey(t, 'open-settings');
  await settle(t);
  return (connection, repo);
}

Future<void> enable(WidgetTester t) async {
  await tapKey(t, 'set-browser');
  await settle(t);
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('off until switched on, and closed again on lock', (t) async {
    final (connection, _) = await open(t);
    expect(connection.handler, isNull);
    await enable(t);
    expect(connection.handler, isNotNull);
    await tapKey(t, 'lock');
    await settle(t);
    expect(connection.handler, isNull);
  });

  testWidgets('pairing shows the code and waits for Allow', (t) async {
    final (connection, repo) = await open(t);
    await enable(t);
    Map<String, Object?>? reply;
    unawaited(connection.handler!(_pair).then((r) => reply = r));
    await t.pump();
    expect(find.textContaining('482913'), findsOneWidget);
    expect(reply, isNull);
    await tapKey(t, 'pair-allow');
    await settle(t);
    expect(reply!['token'], isA<String>());
    expect(repo.meta['browsers'], isNotNull);

    await tapKey(t, 'browser-forget');
    await settle(t);
    expect(repo.meta['browsers'], isNull);
  });

  testWidgets('an unanswered pairing is refused', (t) async {
    final (connection, _) = await open(t);
    await enable(t);
    Map<String, Object?>? reply;
    unawaited(connection.handler!(_pair).then((r) => reply = r));
    await t.pump();
    await t.pump(const Duration(minutes: 2));
    await settle(t);
    expect(reply, {'error': 'refused'});
    expect(find.textContaining('482913'), findsNothing);
  });

  testWidgets('warns that leaving the app locks it', (t) async {
    await open(t);
    await enable(t);
    expect(find.byKey(const Key('browser-lock-warning')), findsOneWidget);
    await t.tap(find.text('Keep unlocked'));
    await settle(t);
    expect(find.byKey(const Key('browser-lock-warning')), findsNothing);
  });
}
