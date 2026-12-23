import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/errors.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';
import 'package:kavach/features/vault/data/schema_migrator.dart';
import 'package:kavach/features/vault/data/vault_repository.dart';
import 'package:kavach/features/vault/data/vault_store.dart';
import 'package:kavach/features/vault/domain/vault_entry.dart';

import '../../../core/crypto/vault_crypto_test.dart' show goldenVaultBase64;

const weak = KdfParams.testOnly;
const stronger = KdfParams(memoryKiB: 256, iterations: 2, parallelism: 1);
final t0 = DateTime.utc(2026, 1, 1);
VaultEntry e(String id) =>
    VaultEntry(id: id, title: id, updatedAt: t0, password: 'secret-$id');

VaultRepository repo(InMemoryVaultStore s, KdfParams p) => VaultRepository(
  store: s,
  crypto: VaultCrypto(params: p),
);

void main() {
  group('automatic KDF upgrade', () {
    test('a vault made with weaker params is re-encrypted with the current ones on unlock', () async {
      final s = InMemoryVaultStore();
      final old = repo(s, weak);
      await old.create('long enough password');
      await old.upsert(e('a'));
      old.lock();

      final fresh = repo(s, stronger);
      await fresh.unlock('long enough password');
      expect(fresh.entries.single.id, 'a');
      expect(
        VaultCrypto(params: stronger).readHeader(s.bytes!).params,
        stronger,
      );

      // And it still opens, with the same password and content.
      fresh.lock();
      await fresh.unlock('long enough password');
      expect(fresh.entries.single.password, 'secret-a');
    });

    test('a vault already at or above the target is not rewritten', () async {
      final s = InMemoryVaultStore();
      final r = repo(s, stronger);
      await r.create('long enough password');
      final before = Uint8List.fromList(s.bytes!);
      r.lock();
      await r.unlock('long enough password');
      expect(s.bytes, before);
    });

    test(
      'a failed upgrade write never blocks unlocking or loses data',
      () async {
        final s = InMemoryVaultStore();
        final old = repo(s, weak);
        await old.create('long enough password');
        await old.upsert(e('a'));
        old.lock();
        final before = Uint8List.fromList(s.bytes!);
        s.failNextWrite = true;
        final fresh = repo(s, stronger);
        await fresh.unlock('long enough password');
        expect(fresh.isUnlocked, isTrue);
        expect(s.bytes, before);
      },
    );
  });

  group('unicode master passwords', () {
    test('composed and decomposed forms open the same vault', () async {
      final s = InMemoryVaultStore();
      final r = repo(s, weak);
      await r.create('pass\u00E9word-long-enough'); // é as one code point
      r.lock();
      await r.unlock('passe\u0301word-long-enough'); // e + combining accent
      expect(r.isUnlocked, isTrue);
    });

    test('full-width characters match their ASCII form (NFKC)', () async {
      final s = InMemoryVaultStore();
      final r = repo(s, weak);
      await r.create('ＡＢＣ-long-enough-password'); // full-width ABC
      r.lock();
      await r.unlock('ABC-long-enough-password');
      expect(r.isUnlocked, isTrue);
    });

    test('a vault created before normalisation existed still opens', () async {
      final s = InMemoryVaultStore();
      final crypto = VaultCrypto(params: weak);
      // Written directly with the raw, un-normalised password, as old builds did.
      s.bytes = await crypto.encryptWithPassword(
        Uint8List.fromList(
          utf8.encode(jsonEncode({'schema': 1, 'entries': []})),
        ),
        'passe\u0301word-long-enough',
      );
      final r = repo(s, weak);
      await r.unlock('passe\u0301word-long-enough');
      expect(r.isUnlocked, isTrue);
    });

    test('a wrong password is still rejected', () async {
      final s = InMemoryVaultStore();
      final r = repo(s, weak);
      await r.create('pass\u00E9word-long-enough');
      r.lock();
      await expectLater(
        r.unlock('passeword-long-enough'),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
    });
  });

  group('backup copy', () {
    test('hasBackup is true only after a second write', () async {
      final s = InMemoryVaultStore();
      final r = repo(s, weak);
      await r.create('long enough password');
      expect(await r.hasBackup(), isFalse);
      await r.upsert(e('a'));
      expect(await r.hasBackup(), isTrue);
    });

    test(
      'unlockFromBackup opens the previous version and makes it current',
      () async {
        final s = InMemoryVaultStore();
        final r = repo(s, weak);
        await r.create('long enough password');
        await r.upsert(e('a'));
        await r.upsert(e('b'));
        r.lock();
        s.bytes = Uint8List.fromList(List.filled(60, 1)); // main file destroyed
        await expectLater(
          r.unlock('long enough password'),
          throwsA(isA<InvalidVaultFormat>()),
        );
        await r.unlockFromBackup('long enough password');
        expect(r.entries.map((x) => x.id), ['a']); // the version before 'b'
        r.lock();
        await r.unlock('long enough password'); // main file is good again
        expect(r.entries.map((x) => x.id), ['a']);
      },
    );

    test('unlockFromBackup with no backup says so', () async {
      final r = repo(InMemoryVaultStore(), weak);
      await expectLater(r.unlockFromBackup('x'), throwsA(isA<VaultNotFound>()));
    });
  });

  group('schema migration', () {
    test('chains steps from an old schema to the current one', () {
      final m = SchemaMigrator(
        current: 3,
        steps: {
          1: (j) => {...j, 'a': true},
          2: (j) => {...j, 'b': true},
        },
      );
      final out = m.migrate({'schema': 1, 'entries': <dynamic>[]});
      expect(out['schema'], 3);
      expect(out['a'], true);
      expect(out['b'], true);
    });

    test('current schema passes through untouched', () {
      const m = SchemaMigrator(current: 1, steps: {});
      final j = {'schema': 1, 'entries': <dynamic>[]};
      expect(m.migrate(j), j);
    });

    test('a newer schema is refused rather than misread', () {
      const m = SchemaMigrator(current: 1, steps: {});
      expect(
        () => m.migrate({'schema': 2}),
        throwsA(isA<UnsupportedVaultVersion>()),
      );
    });

    test('a missing step or missing schema is an error', () {
      final m = SchemaMigrator(current: 3, steps: {2: (j) => j});
      expect(
        () => m.migrate({'schema': 1}),
        throwsA(isA<InvalidVaultFormat>()),
      );
      expect(
        () => m.migrate({'entries': <dynamic>[]}),
        throwsA(isA<InvalidVaultFormat>()),
      );
    });
  });

  group('parser fuzzing', () {
    test('mutated files only ever fail with a VaultException', () async {
      final good = Uint8List.fromList(base64Decode(goldenVaultBase64));
      final crypto = VaultCrypto(params: weak);
      final rnd = Random(99);
      for (var i = 0; i < 300; i++) {
        final f = Uint8List.fromList(good);
        switch (i % 4) {
          case 0:
            f[rnd.nextInt(f.length)] ^= 1 << rnd.nextInt(8);
          case 1:
            final cut = rnd.nextInt(f.length);
            await _expectOnlyVaultErrors(
              crypto,
              Uint8List.sublistView(f, 0, cut),
            );
            continue;
          case 2:
            for (var k = 0; k < 8; k++) {
              f[rnd.nextInt(min(f.length, 120))] = rnd.nextInt(256);
            }
          default:
            await _expectOnlyVaultErrors(
              crypto,
              Uint8List.fromList(
                List.generate(rnd.nextInt(200), (_) => rnd.nextInt(256)),
              ),
            );
            continue;
        }
        await _expectOnlyVaultErrors(crypto, f);
      }
    });
  });
}

Future<void> _expectOnlyVaultErrors(VaultCrypto c, Uint8List f) async {
  try {
    await c.decrypt(f, 'golden-password');
  } on VaultException {
    // fine
  }
}
