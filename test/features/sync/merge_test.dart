import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/sync/merge.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

VaultEntry e(String id, String title, int minute, {String pw = 'pw'}) =>
    VaultEntry(
      id: id,
      title: title,
      password: pw,
      updatedAt: DateTime.utc(2026, 1, 1, 0, minute),
    );

SyncState s(
  List<VaultEntry> entries, [
  Map<String, DateTime> tombs = const {},
]) => SyncState(entries: entries, tombstones: tombs);

DateTime t(int minute) => DateTime.utc(2026, 1, 1, 0, minute);

List<String> titles(SyncState x) =>
    (x.entries.map((e) => '${e.id}:${e.title}').toList()..sort());

void main() {
  test('entries that exist on one side only are copied', () {
    final r = SyncMerge.merge(s([e('a', 'A', 1)]), s([e('b', 'B', 2)]));
    expect(titles(r.merged), ['a:A', 'b:B']);
    expect(r.changedLocal, isTrue);
  });

  test('the newer edit wins and the loser is reported', () {
    final r = SyncMerge.merge(s([e('a', 'old', 1)]), s([e('a', 'new', 5)]));
    expect(titles(r.merged), ['a:new']);
    expect(r.overwritten, ['a']);
    expect(r.changedLocal, isTrue);
  });

  test('a newer local edit is kept and nothing changes locally', () {
    final r = SyncMerge.merge(s([e('a', 'mine', 9)]), s([e('a', 'theirs', 2)]));
    expect(titles(r.merged), ['a:mine']);
    expect(r.changedLocal, isFalse);
    expect(r.overwritten, isEmpty);
  });

  test('identical sides are a no-op', () {
    final r = SyncMerge.merge(s([e('a', 'A', 1)]), s([e('a', 'A', 1)]));
    expect(r.changedLocal, isFalse);
  });

  test('a delete newer than the edit removes the entry', () {
    final r = SyncMerge.merge(s([e('a', 'A', 1)]), s([], {'a': t(5)}));
    expect(r.merged.entries, isEmpty);
    expect(r.merged.tombstones['a'], t(5));
    expect(r.changedLocal, isTrue);
  });

  test('an edit newer than the delete brings the entry back', () {
    final r = SyncMerge.merge(s([], {'a': t(2)}), s([e('a', 'A', 9)]));
    expect(titles(r.merged), ['a:A']);
    expect(r.merged.tombstones.containsKey('a'), isFalse);
  });

  test('a delete at the same instant as an edit wins', () {
    final r = SyncMerge.merge(s([e('a', 'A', 3)]), s([], {'a': t(3)}));
    expect(r.merged.entries, isEmpty);
  });

  test('two tombstones keep the later one', () {
    final r = SyncMerge.merge(s([], {'a': t(2)}), s([], {'a': t(7)}));
    expect(r.merged.tombstones['a'], t(7));
  });

  test('equal timestamps with different content pick the same winner on both devices', () {
    final x = s([e('a', 'one', 4, pw: 'p1')]);
    final y = s([e('a', 'two', 4, pw: 'p2')]);
    expect(
      titles(SyncMerge.merge(x, y).merged),
      titles(SyncMerge.merge(y, x).merged),
    );
  });

  test('merge is commutative, idempotent and associative', () {
    final a = s([e('1', 'a1', 3), e('2', 'a2', 1)], {'9': t(2)});
    final b = s([e('1', 'b1', 5), e('3', 'b3', 1)], {'2': t(4)});
    final c = s([e('9', 'c9', 7), e('3', 'c3', 9)], {'1': t(6)});
    String sig(SyncState x) =>
        '${titles(x)}|${(x.tombstones.entries.map((e) => '${e.key}@${e.value.toIso8601String()}').toList()..sort())}';
    SyncState m(SyncState x, SyncState y) => SyncMerge.merge(x, y).merged;

    expect(sig(m(a, b)), sig(m(b, a)));
    expect(sig(m(a, a)), sig(a));
    expect(sig(m(m(a, b), c)), sig(m(a, m(b, c))));
    expect(sig(m(m(a, b), c)), sig(m(c, m(b, a))));
  });

  test('after both sides merge, a second round changes nothing', () {
    final a = s([e('1', 'a', 3)], {'2': t(4)});
    final b = s([e('1', 'b', 5), e('2', 'x', 1)]);
    final ab = SyncMerge.merge(a, b).merged;
    final ba = SyncMerge.merge(b, a).merged;
    expect(SyncMerge.merge(ab, ba).changedLocal, isFalse);
  });

  test('old tombstones are dropped after the retention period', () {
    final r = SyncMerge.merge(
      s([], {
        'old': DateTime.utc(2025, 1, 1),
        'new': DateTime.utc(2026, 5, 20),
      }),
      s([]),
      now: DateTime.utc(2026, 6, 1),
      tombstoneRetention: const Duration(days: 90),
    );
    expect(r.merged.tombstones.keys, ['new']);
  });
}
