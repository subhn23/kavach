import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/bloc/vault_bloc.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';
import 'package:kavach/features/vault/domain/vault_query.dart';

final now = DateTime.utc(2026, 6, 1);
VaultEntry e(String id, {String title = 'x', String pw = ''}) => VaultEntry(
  id: id,
  title: title == 'x' ? 'T$id' : title,
  updatedAt: now,
  password: pw,
);

Future<(VaultRepository, InMemoryVaultStore)> repo() async {
  final s = InMemoryVaultStore();
  final r = VaultRepository(
    store: s,
    crypto: VaultCrypto(params: KdfParams.testOnly),
  );
  await r.create('correct horse battery staple');
  return (r, s);
}

VaultBloc bloc(VaultRepository r) => VaultBloc(r, clock: () => now);

void main() {
  blocTest<VaultBloc, VaultState>(
    'started loads entries from the repository',
    build: () => bloc(
      VaultRepository(
        store: InMemoryVaultStore(),
        crypto: VaultCrypto(params: KdfParams.testOnly),
      ),
    ),
    setUp: null,
    act: (b) async {
      await b.repository.create('correct horse battery staple');
      await b.repository.upsert(e('1'));
      b.add(const VaultEvent.started());
    },
    expect: () => [
      isA<VaultState>()
          .having((s) => s.entries.length, 'entries', 1)
          .having((s) => s.loaded, 'loaded', true),
    ],
  );

  test('saved adds and updates, deleted removes', () async {
    final (r, _) = await repo();
    final b = bloc(r)..add(const VaultEvent.started());
    b.add(VaultEvent.saved(e('1')));
    b.add(VaultEvent.saved(e('1').copyWith(title: 'Renamed')));
    b.add(const VaultEvent.deleted('missing'));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(b.state.entries.single.title, 'Renamed');
    b.add(const VaultEvent.deleted('1'));
    await Future<void>.delayed(const Duration(milliseconds: 300));
    expect(b.state.entries, isEmpty);
    expect(r.tombstones.containsKey('1'), isTrue);
    await b.close();
  });

  test('a failed save keeps the old list and reports the error', () async {
    final (r, s) = await repo();
    final b = bloc(r)..add(const VaultEvent.started());
    b.add(VaultEvent.saved(e('1')));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    s.failNextWrite = true;
    b.add(VaultEvent.saved(e('2')));
    await Future<void>.delayed(const Duration(milliseconds: 200));
    expect(b.state.entries.map((x) => x.id), ['1']);
    expect(b.state.error, VaultError.saveFailed);
    b.add(const VaultEvent.errorDismissed());
    await Future<void>.delayed(const Duration(milliseconds: 50));
    expect(b.state.error, isNull);
    await b.close();
  });

  test(
    'query changes filter the visible list but not the stored one',
    () async {
      final (r, _) = await repo();
      await r.upsertMany([e('1', title: 'GitHub'), e('2', title: 'AWS')]);
      final b = bloc(r)..add(const VaultEvent.started());
      b.add(const VaultEvent.queryChanged(VaultQuery(text: 'aws')));
      await Future<void>.delayed(const Duration(milliseconds: 100));
      expect(b.state.visible.map((x) => x.id), ['2']);
      expect(b.state.entries, hasLength(2));
      await b.close();
    },
  );

  test(
    'rotated sets the new password, resets expiry and updates the date',
    () async {
      final (r, _) = await repo();
      await r.upsert(
        e('1', pw: 'old').copyWith(
          rotationDays: 90,
          expiresAt: now.subtract(const Duration(days: 1)),
        ),
      );
      final b = bloc(r)..add(const VaultEvent.started());
      b.add(const VaultEvent.rotated('1', 'brand-new-password'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
      final x = b.state.entries.single;
      expect(x.password, 'brand-new-password');
      expect(x.expiresAt, now.add(const Duration(days: 90)));
      expect(x.updatedAt, now);
      await b.close();
    },
  );

  test('the audit reflects current entries', () async {
    final (r, _) = await repo();
    await r.upsertMany([e('1', pw: 'password'), e('2', pw: 'password')]);
    final b = bloc(r)..add(const VaultEvent.started());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(b.state.audit.isClean, isFalse);
    await b.close();
  });

  test('a locked repository yields an empty state, never a crash', () async {
    final (r, _) = await repo();
    r.lock();
    final b = bloc(r)..add(const VaultEvent.started());
    await Future<void>.delayed(const Duration(milliseconds: 100));
    expect(b.state.entries, isEmpty);
    await b.close();
  });
}
