import 'dart:math';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/errors.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

void main() {
  late InMemoryVaultStore store;
  late VaultRepository repo;
  final t0 = DateTime.utc(2026, 12, 23);

  VaultRepository build() => VaultRepository(
    store: store,
    crypto: VaultCrypto(params: KdfParams.testOnly, random: Random(3)),
  );

  VaultEntry entry(String id, {String title = 'GitHub'}) =>
      VaultEntry(id: id, title: title, updatedAt: t0, password: 'pw-$id');

  setUp(() {
    store = InMemoryVaultStore();
    repo = build();
  });

  group('lifecycle', () {
    test('starts locked and without a vault', () async {
      expect(repo.isUnlocked, isFalse);
      expect(await repo.exists(), isFalse);
    });

    test('create makes an unlocked, empty, persisted vault', () async {
      await repo.create('master-pw');
      expect(repo.isUnlocked, isTrue);
      expect(repo.entries, isEmpty);
      expect(await repo.exists(), isTrue);
    });

    test('create refuses to overwrite an existing vault', () async {
      await repo.create('master-pw');
      expect(build().create('other'), throwsA(isA<VaultAlreadyExists>()));
    });

    test('unlock with the right password restores entries', () async {
      await repo.create('master-pw');
      await repo.upsert(entry('1'));
      final other = build();
      await other.unlock('master-pw');
      expect(other.entries.single.password, 'pw-1');
    });

    test('unlock with the wrong password fails and stays locked', () async {
      await repo.create('master-pw');
      final other = build();
      await expectLater(
        other.unlock('nope'),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
      expect(other.isUnlocked, isFalse);
    });

    test('unlock with no vault throws VaultNotFound', () {
      expect(repo.unlock('x'), throwsA(isA<VaultNotFound>()));
    });

    test('lock clears memory and blocks access', () async {
      await repo.create('master-pw');
      await repo.upsert(entry('1'));
      repo.lock();
      expect(repo.isUnlocked, isFalse);
      expect(() => repo.entries, throwsA(isA<VaultLocked>()));
      expect(repo.upsert(entry('2')), throwsA(isA<VaultLocked>()));
    });
  });

  group('entries', () {
    setUp(() => repo.create('master-pw'));

    test('upsert inserts then updates by id', () async {
      await repo.upsert(entry('1'));
      await repo.upsert(entry('1', title: 'Renamed'));
      expect(repo.entries.length, 1);
      expect(repo.entries.single.title, 'Renamed');
    });

    test('delete removes the entry and persists', () async {
      await repo.upsert(entry('1'));
      await repo.upsert(entry('2'));
      await repo.delete('1');
      final other = build();
      await other.unlock('master-pw');
      expect(other.entries.map((e) => e.id), ['2']);
    });

    test('entries list is unmodifiable', () async {
      await repo.upsert(entry('1'));
      expect(() => repo.entries.add(entry('x')), throwsUnsupportedError);
    });

    test('stored bytes never contain plaintext secrets', () async {
      await repo.upsert(entry('1').copyWith(password: 'SuperSecret123'));
      final raw = String.fromCharCodes((await store.read())!);
      expect(raw, isNot(contains('SuperSecret123')));
      expect(raw, isNot(contains('GitHub')));
    });

    test('a failed write leaves the in-memory vault unchanged', () async {
      await repo.upsert(entry('1'));
      store.failNextWrite = true;
      await expectLater(repo.upsert(entry('2')), throwsA(isA<Exception>()));
      expect(repo.entries.map((e) => e.id), ['1']);
    });
  });

  group('changeMasterPassword', () {
    test('re-encrypts: new password works, old does not', () async {
      await repo.create('old-pw');
      await repo.upsert(entry('1'));
      await repo.changeMasterPassword(current: 'old-pw', next: 'new-pw');

      final a = build();
      await a.unlock('new-pw');
      expect(a.entries.single.id, '1');
      await expectLater(
        build().unlock('old-pw'),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
    });

    test('requires the correct current password', () async {
      await repo.create('old-pw');
      await expectLater(
        repo.changeMasterPassword(current: 'bad', next: 'new-pw'),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
      await build().unlock('old-pw'); // still intact
    });

    test('uses a new salt', () async {
      await repo.create('old-pw');
      final before = await store.read();
      await repo.changeMasterPassword(current: 'old-pw', next: 'new-pw');
      final crypto = VaultCrypto(params: KdfParams.testOnly);
      final saltBefore = crypto.readHeader(before!).salt;
      final saltAfter = crypto.readHeader((await store.read())!).salt;
      expect(saltAfter, isNot(saltBefore));
    });
  });

  test(
    'a corrupt vault file surfaces a VaultException, never a crash',
    () async {
      await repo.create('master-pw');
      await store.write(store.bytes!.sublist(0, 10));
      expect(build().unlock('master-pw'), throwsA(isA<VaultException>()));
    },
  );
}
