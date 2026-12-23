import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/health/view/health_page.dart';

import '../../load_fonts.dart';
import '../../support/harness.dart';

void main() {
  setUpAll(loadKavachFonts);
  final soon = fixedNow.add(const Duration(days: 5));
  final past = fixedNow.subtract(const Duration(days: 2));
  final later = fixedNow.add(const Duration(days: 200));

  testWidgets('groups entries into expired, expiring soon and healthy', (
    t,
  ) async {
    final h = await Harness.create(
      entries: [
        entry(
          '1',
          'Old VPN',
          password: 'Tr0ub4dor&3-horse-staple-XQ',
          expiresAt: past,
        ),
        entry(
          '2',
          'AWS',
          password: 'Different-Passw0rd-Entirely!',
          expiresAt: soon,
        ),
        entry(
          '3',
          'Bank',
          password: 'Third-unique-Passw0rd-here#',
          expiresAt: later,
        ),
        entry('4', 'No expiry', password: 'Fourth-unique-Passw0rd-xyz#'),
      ],
    );
    await h.pump(t, const HealthPage());
    expect(find.byKey(const Key('health-expired-1')), findsOneWidget);
    expect(find.byKey(const Key('health-soon-2')), findsOneWidget);
    expect(find.byKey(const Key('health-ok-3')), findsOneWidget);
    expect(find.byKey(const Key('health-ok-4')), findsNothing);
    expect(find.text('Expired 2 days ago'), findsOneWidget);
  });

  testWidgets('shows a clean bill of health when nothing needs attention', (
    t,
  ) async {
    final h = await Harness.create(
      entries: [entry('1', 'Fine', password: 'Tr0ub4dor&3-horse-staple-XQ')],
    );
    await h.pump(t, const HealthPage());
    expect(find.byKey(const Key('health-clean')), findsOneWidget);
  });

  testWidgets('the audit lists weak, reused and old passwords', (t) async {
    final h = await Harness.create(
      entries: [
        entry('1', 'A', password: 'password'),
        entry('2', 'B', password: 'password'),
        entry(
          '3',
          'C',
          password: 'Tr0ub4dor&3-horse-staple-XQ',
        ).copyWith(updatedAt: fixedNow.subtract(const Duration(days: 500))),
      ],
    );
    await h.pump(t, const HealthPage());
    expect(find.byKey(const Key('audit-weak')), findsOneWidget);
    expect(find.byKey(const Key('audit-reused')), findsOneWidget);
    expect(find.byKey(const Key('audit-old')), findsOneWidget);
    expect(find.byKey(const Key('audit-weak-1')), findsOneWidget);
    expect(find.byKey(const Key('audit-reused-2')), findsOneWidget);
    expect(find.byKey(const Key('audit-old-3')), findsOneWidget);
  });

  testWidgets(
    'Rotate generates, shows, and saves a new password and resets expiry',
    (t) async {
      final h = await Harness.create(
        entries: [
          entry(
            '1',
            'AWS',
            password: 'Different-Passw0rd-Entirely!',
            expiresAt: soon,
            rotationDays: 90,
          ),
        ],
      );
      await h.pump(t, const HealthPage());
      await tapKey(t, 'health-rotate-1');
      await t.pump(const Duration(milliseconds: 300));
      expect(find.byKey(const Key('rotate-candidate')), findsOneWidget);
      await t.tap(find.byKey(const Key('confirm-rotate')));
      await settle(t);
      final e = h.services.repository.entries.single;
      expect(e.password, isNot('Different-Passw0rd-Entirely!'));
      expect(e.expiresAt, fixedNow.add(const Duration(days: 90)));
      expect(find.byKey(const Key('health-soon-1')), findsNothing);
    },
  );

  testWidgets('tapping an item asks to open it', (t) async {
    String? opened;
    final h = await Harness.create(
      entries: [entry('1', 'AWS', password: 'password', expiresAt: soon)],
    );
    await h.pump(t, HealthPage(onOpen: (id) => opened = id));
    await t.tap(find.byKey(const Key('health-soon-1')));
    expect(opened, '1');
  });

  testWidgets('renders on a phone', (t) async {
    final h = await Harness.create(
      entries: [entry('1', 'AWS', password: 'password', expiresAt: soon)],
    );
    await h.pump(t, const HealthPage(), size: const Size(360, 740));
    expect(t.takeException(), isNull);
  });
}
