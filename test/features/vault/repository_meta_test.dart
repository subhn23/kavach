import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

const pw = 'correct horse battery staple';

VaultRepository repo(InMemoryVaultStore s) => VaultRepository(
  store: s,
  crypto: VaultCrypto(params: KdfParams.testOnly),
);

void main() {
  test('meta is empty on a new vault', () async {
    final r = repo(InMemoryVaultStore());
    await r.create(pw);
    expect(r.meta, isEmpty);
  });

  test('meta survives lock, unlock and entry writes', () async {
    final store = InMemoryVaultStore();
    final r = repo(store);
    await r.create(pw);
    await r.setMeta('sync', {
      'id': 'abc',
      'peers': [1, 2],
    });
    await r.upsert(
      VaultEntry(id: '1', title: 'A', updatedAt: DateTime.utc(2026)),
    );
    r.lock();
    final r2 = repo(store);
    await r2.unlock(pw);
    expect(r2.meta['sync'], {
      'id': 'abc',
      'peers': [1, 2],
    });
    expect(r2.entries, hasLength(1));
  });

  test('meta survives a master password change and replaceAll', () async {
    final store = InMemoryVaultStore();
    final r = repo(store);
    await r.create(pw);
    await r.setMeta('k', 'v');
    await r.changeMasterPassword(current: pw, next: 'another long password!');
    await r.replaceAll(const [], const {});
    r.lock();
    final r2 = repo(store);
    await r2.unlock('another long password!');
    expect(r2.meta['k'], 'v');
  });

  test('removing a meta key', () async {
    final r = repo(InMemoryVaultStore());
    await r.create(pw);
    await r.setMeta('k', 'v');
    await r.setMeta('k', null);
    expect(r.meta.containsKey('k'), isFalse);
  });

  test('meta is locked away with the vault', () async {
    final r = repo(InMemoryVaultStore());
    await r.create(pw);
    r.lock();
    expect(() => r.meta, throwsA(anything));
  });

  test('a failed write leaves meta unchanged', () async {
    final store = InMemoryVaultStore();
    final r = repo(store);
    await r.create(pw);
    store.failNextWrite = true;
    await expectLater(r.setMeta('k', 'v'), throwsA(anything));
    expect(r.meta, isEmpty);
  });
}
