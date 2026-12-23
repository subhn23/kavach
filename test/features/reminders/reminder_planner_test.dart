import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/reminders/reminder_planner.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

final now = DateTime(2026, 6, 1, 8); // local time
VaultEntry e(String id, DateTime? exp, {String title = 'GitHub'}) =>
    VaultEntry(id: id, title: title, updatedAt: now, expiresAt: exp);

void main() {
  const days = [14, 7, 1];

  test('plans one reminder per offset plus one on the day, at 09:00', () {
    final plan = ReminderPlanner.plan(
      [e('a', DateTime(2026, 7, 1, 12))],
      now: now,
      days: days,
      hideNames: false,
    );
    expect(plan.map((r) => r.fireAt), [
      DateTime(2026, 6, 17, 9),
      DateTime(2026, 6, 24, 9),
      DateTime(2026, 6, 30, 9),
      DateTime(2026, 7, 1, 9),
    ]);
    expect(plan.map((r) => r.kind), [
      ReminderKind.warning,
      ReminderKind.warning,
      ReminderKind.warning,
      ReminderKind.expiresToday,
    ]);
  });

  test('drops reminders that are already in the past', () {
    final plan = ReminderPlanner.plan(
      [e('a', DateTime(2026, 6, 5, 12))],
      now: now,
      days: days,
      hideNames: false,
    );
    expect(plan.map((r) => r.fireAt), [
      DateTime(2026, 6, 4, 9),
      DateTime(2026, 6, 5, 9),
    ]);
  });

  test(
    'an already expired entry gets one overdue reminder tomorrow morning',
    () {
      final plan = ReminderPlanner.plan(
        [e('a', DateTime(2026, 5, 20))],
        now: now,
        days: days,
        hideNames: false,
      );
      expect(plan.single.kind, ReminderKind.overdue);
      expect(plan.single.fireAt, DateTime(2026, 6, 2, 9));
    },
  );

  test('entries without an expiry produce nothing', () {
    expect(
      ReminderPlanner.plan(
        [e('a', null)],
        now: now,
        days: days,
        hideNames: false,
      ),
      isEmpty,
    );
  });

  test('titles name the entry, or stay generic when names are hidden', () {
    final named = ReminderPlanner.plan(
      [e('a', DateTime(2026, 6, 5, 12), title: 'AWS root')],
      now: now,
      days: days,
      hideNames: false,
    );
    expect(named.first.title, contains('AWS root'));
    final hidden = ReminderPlanner.plan(
      [e('a', DateTime(2026, 6, 5, 12), title: 'AWS root')],
      now: now,
      days: days,
      hideNames: true,
    );
    for (final r in hidden) {
      expect('${r.title} ${r.body}', isNot(contains('AWS')));
    }
  });

  test('ids are stable and unique per entry, day offset and kind', () {
    final p1 = ReminderPlanner.plan(
      [e('a', DateTime(2026, 7, 1)), e('b', DateTime(2026, 7, 1))],
      now: now,
      days: days,
      hideNames: false,
    );
    final p2 = ReminderPlanner.plan(
      [e('a', DateTime(2026, 7, 1)), e('b', DateTime(2026, 7, 1))],
      now: now,
      days: days,
      hideNames: false,
    );
    expect(p1.map((r) => r.id), p2.map((r) => r.id));
    expect(p1.map((r) => r.id).toSet().length, p1.length);
  });

  test('duplicate offsets and zero are handled', () {
    final plan = ReminderPlanner.plan(
      [e('a', DateTime(2026, 7, 1))],
      now: now,
      days: [7, 7, 0],
      hideNames: false,
    );
    expect(plan.map((r) => r.fireAt).toSet().length, plan.length);
  });

  group('ReminderSync', () {
    test('cancels removed reminders and schedules new ones', () async {
      final fake = FakeNotifier();
      final sync = ReminderSync(fake);
      await sync.apply(
        ReminderPlanner.plan(
          [e('a', DateTime(2026, 7, 1))],
          now: now,
          days: days,
          hideNames: false,
        ),
      );
      expect(fake.scheduled.length, 4);
      await sync.apply(
        ReminderPlanner.plan(
          [e('a', DateTime(2026, 8, 1))],
          now: now,
          days: days,
          hideNames: false,
        ),
      );
      // Same ids, new dates: replaced in place, nothing cancelled.
      expect(fake.scheduled.length, 4);
      expect(fake.cancelled, isEmpty);
      expect(fake.scheduled.values.every((r) => r.fireAt.month >= 7), isTrue);
      await sync.apply(const []);
      expect(fake.scheduled, isEmpty);
      expect(fake.cancelled.length, 4);
    });

    test(
      'the first apply clears reminders left by a previous run, once',
      () async {
        final fake = FakeNotifier();
        final sync = ReminderSync(fake);
        await sync.apply(const []);
        await sync.apply(const []);
        expect(fake.cancelAllCalls, 1);
      },
    );

    test('unchanged plan makes no platform calls', () async {
      final fake = FakeNotifier();
      final sync = ReminderSync(fake);
      final plan = ReminderPlanner.plan(
        [e('a', DateTime(2026, 7, 1))],
        now: now,
        days: days,
        hideNames: false,
      );
      await sync.apply(plan);
      final calls = fake.calls;
      await sync.apply(plan);
      expect(fake.calls, calls);
    });
  });
}

class FakeNotifier implements ReminderNotifier {
  final scheduled = <int, Reminder>{};
  final cancelled = <int>[];
  int calls = 0;
  @override
  Future<void> schedule(Reminder r) async {
    calls++;
    scheduled[r.id] = r;
  }

  int cancelAllCalls = 0;
  @override
  Future<void> cancelAll() async {
    cancelAllCalls++;
    scheduled.clear();
  }

  @override
  Future<void> cancel(int id) async {
    calls++;
    cancelled.add(id);
    scheduled.remove(id);
  }
}
