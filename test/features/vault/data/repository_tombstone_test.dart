import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/errors.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

const pw = 'correct horse battery staple';
final t0 = DateTime.utc(2026, 1, 1);
VaultEntry e(String id) => VaultEntry(id: id, title: id, updatedAt: t0);

Future<(VaultRepository, InMemoryVaultStore)> make() async {
  final s = InMemoryVaultStore();
  final r = VaultRepository(
    store: s,
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await r.create(pw);
  return (r, s);
}

void main() {
  test('delete records a tombstone that survives lock and unlock', () async {
    final (r, _) = await make();
    await r.upsert(e('a'));
    await r.delete('a', at: DateTime.utc(2026, 2, 2));
    expect(r.entries, isEmpty);
    expect(r.tombstones['a'], DateTime.utc(2026, 2, 2));
    r.lock();
    await r.unlock(pw);
    expect(r.tombstones['a'], DateTime.utc(2026, 2, 2));
  });

  test('deleting an unknown id changes nothing', () async {
    final (r, _) = await make();
    await r.delete('nope');
    expect(r.tombstones, isEmpty);
  });

  test('saving an entry again clears its tombstone', () async {
    final (r, _) = await make();
    await r.upsert(e('a'));
    await r.delete('a');
    await r.upsert(e('a'));
    expect(r.tombstones, isEmpty);
  });

  test('upsertMany writes once and is all-or-nothing', () async {
    final (r, s) = await make();
    s.failNextWrite = true;
    await expectLater(r.upsertMany([e('a'), e('b')]), throwsA(anything));
    expect(r.entries, isEmpty);
    await r.upsertMany([e('a'), e('b')]);
    expect(r.entries.map((x) => x.id), ['a', 'b']);
  });

  test('replaceAll swaps entries and tombstones together', () async {
    final (r, _) = await make();
    await r.upsert(e('a'));
    await r.replaceAll([e('z')], {'a': t0});
    expect(r.entries.map((x) => x.id), ['z']);
    expect(r.tombstones.keys, ['a']);
  });

  test('tombstones are inaccessible while locked', () async {
    final (r, _) = await make();
    r.lock();
    expect(() => r.tombstones, throwsA(isA<VaultLocked>()));
  });

  test('an older vault without tombstones or new fields still opens', () async {
    final (r, _) = await make();
    await r.upsert(e('a'));
    r.lock();
    await r.unlock(pw);
    expect(r.entries.single.type, EntryType.login);
    expect(r.entries.single.tags, isEmpty);
    expect(r.entries.single.favorite, isFalse);
  });
}
