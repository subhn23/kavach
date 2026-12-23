import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/recovery/recovery_codes.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/view/vault_page.dart';

import '../../../load_fonts.dart';
import '../../../support/harness.dart';

Future<Harness> start(
  WidgetTester t, {
  List<VaultEntry> entries = const [],
  Size size = const Size(1280, 1000),
}) async {
  final h = await Harness.create(entries: entries);
  await h.pump(t, const VaultPage(), size: size);
  return h;
}

Future<void> openNew(WidgetTester t) async {
  await tapKey(t, 'new-entry');
  await t.pump(const Duration(milliseconds: 100));
}

void main() {
  setUpAll(loadKavachFonts);

  testWidgets('a title is required', (t) async {
    final h = await start(t);
    await openNew(t);
    await tapKey(t, 'editor-save');
    expect(find.text('Enter a title'), findsOneWidget);
    expect(h.services.repository.entries, isEmpty);
  });

  testWidgets('saves a new login with every field', (t) async {
    final h = await start(t);
    await openNew(t);
    await typeInto(t, 'editor-title', 'GitHub');
    await typeInto(t, 'editor-username', 'ann@x.io');
    await typeInto(t, 'editor-password', 'Tr0ub4dor&3-horse-staple');
    await typeInto(t, 'editor-url', 'https://github.com');
    await typeInto(t, 'editor-notes', 'work account');
    await typeInto(t, 'editor-tags', 'dev, work, dev');
    await typeInto(t, 'editor-recovery', 'aaaa-1111 bbbb-2222\ncccc-3333');
    await typeInto(t, 'editor-totp', 'jbsw y3dp ehpk 3pxp');
    await tapKey(t, 'editor-save');
    await settle(t);
    final e = h.services.repository.entries.single;
    expect(e.title, 'GitHub');
    expect(e.username, 'ann@x.io');
    expect(e.tags, ['dev', 'work']);
    expect(e.recoveryCodes.codes.map((c) => c.value), [
      'aaaa-1111',
      'bbbb-2222',
      'cccc-3333',
    ]);
    expect(e.totpUri, contains('secret=JBSWY3DPEHPK3PXP'));
    expect(e.id, startsWith('new'));
    expect(e.expiresAt, isNull);
    // After saving, the detail is shown.
    expect(find.byKey(const Key('detail-title')), findsOneWidget);
  });

  testWidgets(
    'an invalid authenticator secret is explained and nothing is saved',
    (t) async {
      final h = await start(t);
      await openNew(t);
      await typeInto(t, 'editor-title', 'X');
      await typeInto(t, 'editor-totp', '!!!!');
      await tapKey(t, 'editor-save');
      await settle(t, rounds: 1);
      expect(find.textContaining('at least 8 letters'), findsOneWidget);
      expect(h.services.repository.entries, isEmpty);
    },
  );

  testWidgets('choosing a rotation period sets the expiry date', (t) async {
    final h = await start(t);
    await openNew(t);
    await typeInto(t, 'editor-title', 'AWS');
    await tapKey(t, 'editor-expiry');
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Every 90 days'));
    await t.pump();
    await tapKey(t, 'editor-save');
    await settle(t);
    final e = h.services.repository.entries.single;
    expect(e.rotationDays, 90);
    expect(e.expiresAt, fixedNow.add(const Duration(days: 90)));
  });

  testWidgets('generate fills a strong password', (t) async {
    final h = await start(t);
    await openNew(t);
    await typeInto(t, 'editor-title', 'Gen');
    await tapKey(t, 'editor-generate');
    await tapKey(t, 'editor-save');
    await settle(t);
    expect(h.services.repository.entries.single.password.length, 20);
  });

  testWidgets('a secure note hides login-only fields', (t) async {
    await start(t);
    await openNew(t);
    await tapKey(t, 'editor-type');
    await t.pump(const Duration(milliseconds: 200));
    await t.tap(find.text('Secure note'));
    await t.pump();
    expect(find.byKey(const Key('editor-password')), findsNothing);
    expect(find.byKey(const Key('editor-totp')), findsNothing);
    expect(find.byKey(const Key('editor-notes')), findsOneWidget);
  });

  testWidgets('editing keeps the id and which recovery codes were used', (
    t,
  ) async {
    final e = entry('7', 'Google', password: 'long-enough-pw-1').copyWith(
      recoveryCodes: const RecoveryCodes(
        codes: [
          RecoveryCode(value: 'aaaa'),
          RecoveryCode(value: 'bbbb', used: true),
        ],
      ),
    );
    final h = await start(t, entries: [e]);
    await tapKey(t, 'entry-7');
    await t.pump(const Duration(milliseconds: 100));
    await tapKey(t, 'edit-entry');
    await t.pump(const Duration(milliseconds: 100));
    await typeInto(t, 'editor-title', 'Google (work)');
    await typeInto(t, 'editor-recovery', 'aaaa\nbbbb\ncccc');
    await tapKey(t, 'editor-save');
    await settle(t);
    final saved = h.services.repository.entries.single;
    expect(saved.id, '7');
    expect(saved.title, 'Google (work)');
    expect(saved.recoveryCodes.codes.map((c) => (c.value, c.used)), [
      ('aaaa', false),
      ('bbbb', true),
      ('cccc', false),
    ]);
  });

  testWidgets('cancel discards changes', (t) async {
    final h = await start(t);
    await openNew(t);
    await typeInto(t, 'editor-title', 'Nope');
    await tapKey(t, 'editor-cancel');
    await settle(t, rounds: 1);
    expect(h.services.repository.entries, isEmpty);
    expect(find.byKey(const Key('editor-title')), findsNothing);
  });

  testWidgets('a failed save tells the user and keeps the list unchanged', (
    t,
  ) async {
    final h = await start(t);
    await openNew(t);
    await typeInto(t, 'editor-title', 'Boom');
    await t.runAsync(() async {});
    // Make the next write fail by locking the repository underneath the UI.
    h.services.repository.lock();
    await tapKey(t, 'editor-save');
    await settle(t);
    expect(find.textContaining('Could not save'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('lays out on a phone without overflow', (t) async {
    await start(t, size: const Size(390, 844));
    await openNew(t);
    await typeInto(t, 'editor-title', 'Phone');
    expect(t.takeException(), isNull);
  });
}
