import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/authenticator/view/authenticator_page.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

const uri1 = 'otpauth://totp/GitHub:ann?secret=JBSWY3DPEHPK3PXP&issuer=GitHub';
const uri2 = 'otpauth://totp/AWS:root?secret=GEZDGNBVGY3TQOJQ&issuer=AWS';

void main() {
  setUpAll(loadKavachFonts);

  testWidgets(
    'lists every entry that has an authenticator secret, with live codes',
    (t) async {
      final h = await Harness.create(
        entries: [
          entry('1', 'GitHub', username: 'ann', totpUri: uri1),
          entry('2', 'AWS', username: 'root', totpUri: uri2),
          entry('3', 'No otp', password: 'x-long-password-1'),
        ],
      );
      await h.pump(t, const AuthenticatorPage());
      expect(find.byKey(const Key('auth-1')), findsOneWidget);
      expect(find.byKey(const Key('auth-2')), findsOneWidget);
      expect(find.byKey(const Key('auth-3')), findsNothing);
      expect(find.byKey(const Key('otp-code')), findsNWidgets(2));
      expect(find.byKey(const Key('otp-next')), findsNWidgets(2));
    },
  );

  testWidgets('tapping a code copies it', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'GitHub', totpUri: uri1)],
    );
    await h.pump(t, const AuthenticatorPage());
    await t.tap(find.byKey(const Key('otp-code')));
    await t.pump();
    expect(h.clipboard.text, matches(RegExp(r'^\d{6}$')));
    await t.pump(const Duration(seconds: 3));
  });

  testWidgets('empty state explains how to add', (t) async {
    final h = await Harness.create();
    await h.pump(t, const AuthenticatorPage());
    expect(find.byKey(const Key('auth-empty')), findsOneWidget);
  });

  group('adding', () {
    Future<Harness> open(WidgetTester t) async {
      final h = await Harness.create();
      await h.pump(t, const AuthenticatorPage());
      await tapKey(t, 'auth-add');
      await t.pump(const Duration(milliseconds: 300));
      return h;
    }

    testWidgets('by pasting a secret with issuer and account', (t) async {
      final h = await open(t);
      await typeInto(t, 'auth-input', 'jbsw y3dp ehpk 3pxp');
      await typeInto(t, 'auth-issuer', 'GitHub');
      await typeInto(t, 'auth-account', 'ann');
      await tapKey(t, 'auth-submit');
      await settle(t);
      final e = h.services.repository.entries.single;
      expect(e.type, EntryType.totpOnly);
      expect(e.title, 'GitHub');
      expect(e.username, 'ann');
      expect(e.totpUri, contains('JBSWY3DPEHPK3PXP'));
      expect(find.byKey(Key('auth-${e.id}')), findsOneWidget);
    });

    testWidgets('by pasting an otpauth link, taking names from it', (t) async {
      final h = await open(t);
      await typeInto(t, 'auth-input', uri2);
      await tapKey(t, 'auth-submit');
      await settle(t);
      expect(h.services.repository.entries.single.title, 'AWS');
    });

    testWidgets(
      'by pasting a Google Authenticator export with several accounts',
      (t) async {
        final h = await open(t);
        List<int> v(int n) => [n];
        final secretA = utf8.encode('12345678901234567890');
        List<int> f(int n, List<int> b) => [n << 3 | 2, b.length, ...b];
        final a = [
          ...f(1, secretA),
          ...f(2, utf8.encode('ann')),
          ...f(3, utf8.encode('GitHub')),
          0x20,
          ...v(1),
          0x28,
          ...v(1),
          0x30,
          ...v(2),
        ];
        final b = [
          ...f(1, secretA),
          ...f(2, utf8.encode('root')),
          ...f(3, utf8.encode('AWS')),
          0x20,
          ...v(1),
          0x28,
          ...v(1),
          0x30,
          ...v(2),
        ];
        final payload = [...f(1, a), ...f(1, b)];
        await typeInto(
          t,
          'auth-input',
          'otpauth-migration://offline?data=${Uri.encodeQueryComponent(base64Encode(payload))}',
        );
        await tapKey(t, 'auth-submit');
        await settle(t);
        expect(
          h.services.repository.entries.map((e) => e.title),
          unorderedEquals(['GitHub', 'AWS']),
        );
      },
    );

    testWidgets('a bad secret shows an error and adds nothing', (t) async {
      final h = await open(t);
      await typeInto(t, 'auth-input', 'nope!');
      await tapKey(t, 'auth-submit');
      await settle(t, rounds: 1);
      expect(find.textContaining('at least 8 letters'), findsOneWidget);
      expect(h.services.repository.entries, isEmpty);
    });
  });

  group('QR scanning', () {
    testWidgets('no scan button when the device cannot scan', (t) async {
      final h = await Harness.create();
      await h.pump(t, const AuthenticatorPage());
      await tapKey(t, 'auth-add');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('auth-scan')), findsNothing);
    });

    testWidgets('a scanned code is filled in and can be added', (t) async {
      final qr = FakeQr()..result = uri1;
      final h = await Harness.create(qr: qr);
      await h.pump(t, const AuthenticatorPage());
      await tapKey(t, 'auth-add');
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'auth-scan');
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'auth-submit');
      await settle(t);
      expect(h.services.repository.entries.single.title, 'GitHub');
    });

    testWidgets('backing out of the scanner leaves the field alone', (t) async {
      final qr = FakeQr();
      final h = await Harness.create(qr: qr);
      await h.pump(t, const AuthenticatorPage());
      await tapKey(t, 'auth-add');
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'auth-scan');
      await t.pump(const Duration(milliseconds: 300));
      await tapKey(t, 'auth-submit');
      await t.pump();
      expect(find.textContaining('Paste'), findsWidgets);
      expect(h.services.repository.entries, isEmpty);
    });
  });

  testWidgets('deleting an account asks first', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'GitHub', totpUri: uri1)],
    );
    await h.pump(t, const AuthenticatorPage());
    await tapKey(t, 'auth-delete-1');
    await t.pump(const Duration(milliseconds: 300));
    await t.tap(find.byKey(const Key('confirm-delete')));
    await settle(t);
    expect(h.services.repository.entries, isEmpty);
  });

  testWidgets(
    'removing the authenticator keeps a login entry that has a password',
    (t) async {
      final h = await Harness.create(
        entries: [
          entry('1', 'GitHub', password: 'long-pass-word-1', totpUri: uri1),
        ],
      );
      await h.pump(t, const AuthenticatorPage());
      await tapKey(t, 'auth-delete-1');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('password stays'), findsOneWidget);
      await t.tap(find.byKey(const Key('confirm-delete')));
      await settle(t);
      final e = h.services.repository.entries.single;
      expect(e.totpUri, isNull);
      expect(e.password, 'long-pass-word-1');
    },
  );

  testWidgets('renaming updates the title', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'GitHub', totpUri: uri1)],
    );
    await h.pump(t, const AuthenticatorPage());
    await tapKey(t, 'auth-rename-1');
    await t.pump(const Duration(milliseconds: 300));
    await typeInto(t, 'auth-rename-field', 'GitHub (work)');
    await t.tap(find.byKey(const Key('auth-rename-save')));
    await settle(t);
    expect(h.services.repository.entries.single.title, 'GitHub (work)');
  });

  testWidgets('export writes otpauth links after a warning', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'GitHub', totpUri: uri1)],
    );
    await h.pump(t, const AuthenticatorPage());
    await tapKey(t, 'auth-export');
    await t.pump(const Duration(milliseconds: 300));
    expect(find.textContaining('unencrypted'), findsOneWidget);
    await t.tap(find.byKey(const Key('auth-export-confirm')));
    await t.pump(const Duration(milliseconds: 300));
    final saved = h.files.saved.values.single;
    expect(utf8.decode(saved), contains('otpauth://totp/'));
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('renders on a phone without overflow', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'GitHub', username: 'ann', totpUri: uri1)],
    );
    await h.pump(t, const AuthenticatorPage(), size: const Size(360, 740));
    expect(t.takeException(), isNull);
  });
}
