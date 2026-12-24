import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:kavach/app/app.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:sutra_ui/sutra_ui.dart';

/// End-to-end flow on a real device/desktop:
///   flutter test integration_test -d macos
const _pw = 'correct horse battery staple';

Finder _field(String key) => find.descendant(
  of: find.byKey(Key(key)),
  matching: find.byType(EditableText),
);

/// Real file store. Debug builds run pure-Dart Argon2 far slower than release,
/// so the flow uses the low-cost test parameters; cost is covered elsewhere.
VaultRepository _realRepo(File file) => VaultRepository(
  store: FileVaultStore(file),
  crypto: VaultCrypto(params: KdfParams.testOnly),
);

/// Focuses the field first, as a user would, then types.
Future<void> _enter(WidgetTester t, String key, String text) async {
  await t.tap(_field(key));
  await t.pump();
  await t.enterText(_field(key), text);
  await t.pump();
}

Future<void> _waitFor(WidgetTester t, Finder f) async {
  for (var i = 0; i < 150 && f.evaluate().isEmpty; i++) {
    await t.pump(const Duration(milliseconds: 100));
  }
  if (f.evaluate().isEmpty) {
    final texts = find
        .byType(Text)
        .evaluate()
        .map((e) => (e.widget as Text).data)
        .whereType<String>()
        .toList();
    // ignore: avoid_print
    print('SCREEN TEXTS while waiting for $f: $texts');
  }
  expect(f, findsOneWidget);
}

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets(
    'e2e: create vault, add an entry, lock, restart, unlock, generator',
    (t) async {
      final dir = await Directory.systemTemp.createTemp('kavach_e2e');
      addTearDown(() => dir.delete(recursive: true));
      final file = File('${dir.path}/vault.kvch');

      await t.pumpWidget(KavachApp(repository: _realRepo(file)));
      await _waitFor(t, find.text('Create your vault'));

      // Create.
      await _enter(t, 'create-password', _pw);
      await _enter(t, 'create-confirm', _pw);
      await t.ensureVisible(find.byKey(const Key('create-ack')));
      await t.tap(find.byKey(const Key('create-ack')));
      await t.pump();
      await t.ensureVisible(find.byKey(const Key('create-submit')));
      await t.tap(find.byKey(const Key('create-submit')));
      await _waitFor(t, find.byKey(const Key('lock')));
      expect(file.existsSync(), isTrue);
      // The file is encrypted: it must not contain the password.
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains(_pw)),
      );

      // Lock, then unlock with a wrong password and the right one.
      await t.tap(find.byKey(const Key('lock')));
      await _waitFor(t, find.text('Unlock Kavach'));
      await _enter(t, 'unlock-password', 'definitely wrong');
      await t.tap(find.byKey(const Key('unlock-submit')));
      await _waitFor(t, find.text('Wrong password'));
      await _enter(t, 'unlock-password', _pw);
      await t.pump();
      await t.tap(find.byKey(const Key('unlock-submit')));
      await _waitFor(t, find.byKey(const Key('lock')));

      // Add an entry through the real UI.
      await _waitFor(t, find.byKey(const Key('vault-empty')));
      await t.tap(find.byKey(const Key('new-entry')).first);
      await t.pump(const Duration(milliseconds: 300));
      await _enter(t, 'editor-title', 'GitHub');
      await _enter(t, 'editor-username', 'ann');
      await _enter(t, 'editor-password', 'e2e-secret-value-123');
      await t.ensureVisible(find.byKey(const Key('editor-save')));
      await t.pump();
      await t.tap(find.byKey(const Key('editor-save')));
      await _waitFor(t, find.text('GitHub'));
      expect(
        String.fromCharCodes(file.readAsBytesSync()),
        isNot(contains('e2e-secret-value-123')),
      );

      // A fresh app instance (restart) finds the same vault and asks to unlock.
      await t.pumpWidget(const SizedBox());
      await t.pumpWidget(KavachApp(repository: _realRepo(file)));
      await _waitFor(t, find.text('Unlock Kavach'));
      await _enter(t, 'unlock-password', _pw);
      await t.tap(find.byKey(const Key('unlock-submit')));
      await _waitFor(t, find.byKey(const Key('lock')));
      // The entry survived the restart. The list loads after the screen appears.
      await _waitFor(t, find.text('GitHub'));

      // Generator still works.
      await t.tap(find.text('Generator').first);
      await t.pumpAndSettle();
      String pwd() =>
          t.widget<SuSelectableText>(find.byKey(const Key('password'))).data;
      final first = pwd();
      expect(first.length, 20);
      await t.ensureVisible(find.byKey(const Key('regenerate')));
      await t.pumpAndSettle();
      await t.tap(find.byKey(const Key('regenerate')));
      await t.pumpAndSettle();
      expect(pwd(), isNot(first));
    },
  );
}
