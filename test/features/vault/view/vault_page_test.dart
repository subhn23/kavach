import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/recovery/recovery_codes.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/view/vault_page.dart';

import '../../../load_fonts.dart';
import '../../../support/harness.dart';

final soon = fixedNow.add(const Duration(days: 3));
const totp = 'otpauth://totp/GitHub:ann?secret=JBSWY3DPEHPK3PXP&issuer=GitHub';

List<VaultEntry> sample() => [
  entry(
    '1',
    'GitHub',
    username: 'ann@x.io',
    password: 'Tr0ub4dor&3-horse-staple',
    totpUri: totp,
    tags: ['dev'],
    url: 'https://github.com',
  ),
  entry(
    '2',
    'AWS root',
    password: 'aws-Secret-9981-xyz!!',
    type: EntryType.apiKey,
    expiresAt: soon,
    rotationDays: 90,
    tags: ['cloud'],
  ),
  entry('3', 'Bank', password: 'bank-Pass-2020-zzz!', favorite: true),
];

void main() {
  setUpAll(loadKavachFonts);

  group('list', () {
    testWidgets('shows entries with favourites first, and an expiry tag', (
      t,
    ) async {
      final h = await Harness.create(entries: sample());
      await h.pump(t, const VaultPage());
      final titles = find.byKey(const Key('entry-title'));
      expect(find.byKey(const Key('entry-3')), findsOneWidget);
      expect(find.byKey(const Key('entry-1')), findsOneWidget);
      expect(find.text('Expires in 3 days'), findsOneWidget);
      final y3 = t.getTopLeft(find.byKey(const Key('entry-3'))).dy;
      final y1 = t.getTopLeft(find.byKey(const Key('entry-1'))).dy;
      expect(y3, lessThan(y1));
      expect(
        titles,
        findsNothing,
      ); // not a public key; guard against leaking secrets in the tree
      expect(find.textContaining('Tr0ub4dor'), findsNothing);
    });

    testWidgets('shows an empty state with a call to action', (t) async {
      final h = await Harness.create();
      await h.pump(t, const VaultPage());
      expect(find.byKey(const Key('vault-empty')), findsOneWidget);
      expect(find.byKey(const Key('new-entry')), findsWidgets);
    });

    testWidgets('search filters and reports when nothing matches', (t) async {
      final h = await Harness.create(entries: sample());
      await h.pump(t, const VaultPage());
      await typeInto(t, 'vault-search', 'aws');
      await settle(t, rounds: 1);
      expect(find.byKey(const Key('entry-2')), findsOneWidget);
      expect(find.byKey(const Key('entry-1')), findsNothing);
      await typeInto(t, 'vault-search', 'zzzz');
      await settle(t, rounds: 1);
      expect(find.byKey(const Key('vault-no-results')), findsOneWidget);
    });

    testWidgets('favourites and needs-rotation filters', (t) async {
      final h = await Harness.create(entries: sample());
      await h.pump(t, const VaultPage());
      await tapKey(t, 'filter-favorites');
      await settle(t, rounds: 1);
      expect(find.byKey(const Key('entry-3')), findsOneWidget);
      expect(find.byKey(const Key('entry-1')), findsNothing);
      await tapKey(t, 'filter-favorites');
      await tapKey(t, 'filter-rotation');
      await settle(t, rounds: 1);
      expect(find.byKey(const Key('entry-2')), findsOneWidget);
      expect(find.byKey(const Key('entry-3')), findsNothing);
    });
  });

  group('detail', () {
    Future<Harness> open(
      WidgetTester t, {
      Size size = const Size(1280, 900),
    }) async {
      final h = await Harness.create(entries: sample());
      await h.pump(t, const VaultPage(), size: size);
      await tapKey(t, 'entry-1');
      await t.pump(const Duration(milliseconds: 100));
      return h;
    }

    testWidgets('hides the password until revealed', (t) async {
      await open(t);
      expect(find.text('Tr0ub4dor&3-horse-staple'), findsNothing);
      await tapKey(t, 'reveal-password');
      expect(find.text('Tr0ub4dor&3-horse-staple'), findsOneWidget);
      await tapKey(t, 'reveal-password');
      expect(find.text('Tr0ub4dor&3-horse-staple'), findsNothing);
    });

    testWidgets('copying the password uses the clipboard service', (t) async {
      final h = await open(t);
      await tapKey(t, 'copy-password');
      await t.pump();
      expect(h.clipboard.text, 'Tr0ub4dor&3-horse-staple');
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('shows a live one-time code for entries with TOTP', (t) async {
      await open(t);
      expect(find.byKey(const Key('otp-code')), findsOneWidget);
      expect(find.byKey(const Key('otp-countdown')), findsOneWidget);
      await t.pumpWidget(const SizedBox());
    });

    testWidgets('on a phone the detail replaces the list, and Back returns', (
      t,
    ) async {
      await open(t, size: const Size(390, 844));
      expect(find.byKey(const Key('entry-3')), findsNothing);
      await tapKey(t, 'detail-back');
      expect(find.byKey(const Key('entry-3')), findsOneWidget);
    });

    testWidgets('toggling favourite persists', (t) async {
      final h = await open(t);
      await tapKey(t, 'favorite-toggle');
      await settle(t);
      expect(
        h.services.repository.entries.firstWhere((e) => e.id == '1').favorite,
        isTrue,
      );
    });

    testWidgets('deleting asks first, and Cancel keeps the entry', (t) async {
      final h = await open(t);
      await tapKey(t, 'delete-entry');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.textContaining('Delete GitHub'), findsOneWidget);
      await t.tap(find.text('Cancel'));
      await t.pump(const Duration(milliseconds: 300));
      expect(h.services.repository.entries, hasLength(3));
      await tapKey(t, 'delete-entry');
      await t.pump(const Duration(milliseconds: 300));
      await t.tap(find.byKey(const Key('confirm-delete')));
      await settle(t);
      expect(
        h.services.repository.entries.map((e) => e.id),
        isNot(contains('1')),
      );
      expect(find.byKey(const Key('entry-1')), findsNothing);
    });
  });

  group('recovery codes', () {
    testWidgets('hidden by default, can be revealed, marked used and copied', (
      t,
    ) async {
      final e = entry(
        '1',
        'Google',
        password: 'x-long-password-123',
      ).copyWith(recoveryCodes: const RecoveryCodesFixture().codes);
      final h = await Harness.create(entries: [e]);
      await h.pump(t, const VaultPage());
      await tapKey(t, 'entry-1');
      await t.pump(const Duration(milliseconds: 100));
      expect(find.text('aaaa-1111'), findsNothing);
      expect(find.textContaining('3 of 4 left'), findsOneWidget);
      await tapKey(t, 'recovery-reveal');
      expect(find.text('aaaa-1111'), findsOneWidget);
      await tapKey(t, 'recovery-used-aaaa-1111');
      await settle(t);
      expect(h.services.repository.entries.single.recoveryCodes.remaining, 2);
      await tapKey(t, 'recovery-copy');
      await t.pump();
      expect(h.clipboard.text, isNot(contains('aaaa-1111')));
      expect(h.clipboard.text, contains('bbbb-2222'));
      await t.pump(const Duration(seconds: 3));
    });

    testWidgets('warns when few codes remain', (t) async {
      final e = entry(
        '1',
        'Google',
      ).copyWith(recoveryCodes: const RecoveryCodesFixture(low: true).codes);
      final h = await Harness.create(entries: [e]);
      await h.pump(t, const VaultPage());
      await tapKey(t, 'entry-1');
      await t.pump(const Duration(milliseconds: 100));
      expect(find.byKey(const Key('recovery-low')), findsOneWidget);
    });
  });

  testWidgets('remaining recovery codes can be saved as a file', (t) async {
    final h = await Harness.create(
      entries: [
        entry(
          '1',
          'GitHub',
        ).copyWith(recoveryCodes: const RecoveryCodesFixture().codes),
      ],
    );
    await h.pump(t, const VaultPage());
    await tapKey(t, 'entry-1');
    await t.pump(const Duration(milliseconds: 100));
    await tapKey(t, 'recovery-export');
    await t.pump();
    final saved = h.files.saved.entries.single;
    expect(saved.key, 'recovery-codes-github.txt');
    final text = String.fromCharCodes(saved.value);
    expect(text, allOf(contains('aaaa-1111'), contains('cccc-3333')));
    expect(text, isNot(contains('dddd-4444')));
  });
}

class RecoveryCodesFixture {
  const RecoveryCodesFixture({this.low = false});
  final bool low;
  RecoveryCodes get codes => low
      ? const RecoveryCodes(
          codes: [
            RecoveryCode(value: 'aaaa-1111'),
            RecoveryCode(value: 'bbbb-2222', used: true),
          ],
        )
      : const RecoveryCodes(
          codes: [
            RecoveryCode(value: 'aaaa-1111'),
            RecoveryCode(value: 'bbbb-2222'),
            RecoveryCode(value: 'cccc-3333'),
            RecoveryCode(value: 'dddd-4444', used: true),
          ],
        );
}
