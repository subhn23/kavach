import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/errors.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';

void main() {
  // Tiny parameters keep tests fast. Production uses KdfParams.standard.
  final crypto = VaultCrypto(params: KdfParams.testOnly, random: Random(1));
  final plain = Uint8List.fromList(utf8.encode('{"secret":"hunter2"}'));
  const pw = 'correct horse battery staple';

  Future<Uint8List> seal([String password = pw, Uint8List? data]) =>
      crypto.encryptWithPassword(data ?? plain, password);

  group('round trip', () {
    test('decrypts what was encrypted', () async {
      final file = await seal();
      final r = await crypto.decrypt(file, pw);
      expect(r.plaintext, plain);
    });

    test('works for empty and large payloads', () async {
      for (final n in [0, 1, 1000, 500000]) {
        final data = Uint8List.fromList(List.generate(n, (i) => i % 251));
        final r = await crypto.decrypt(await seal(pw, data), pw);
        expect(r.plaintext, data, reason: 'size $n');
      }
    });

    test('supports unicode passwords', () async {
      const p = 'pässwörd-密码-🔐';
      expect((await crypto.decrypt(await seal(p), p)).plaintext, plain);
    });

    test(
      're-encrypting with the derived key skips the KDF and uses a fresh nonce',
      () async {
        final file = await seal();
        final opened = await crypto.decrypt(file, pw);
        final again = await crypto.encrypt(plain, opened.key);
        expect(again, isNot(file));
        expect((await crypto.decrypt(again, pw)).plaintext, plain);
      },
    );
  });

  group('confidentiality', () {
    test('plaintext does not appear in the file', () async {
      final file = await seal();
      expect(
        utf8.decode(file, allowMalformed: true),
        isNot(contains('hunter2')),
      );
    });

    test(
      'same input encrypts differently each time (random salt + nonce)',
      () async {
        expect(await seal(), isNot(await seal()));
      },
    );
  });

  group('authentication', () {
    test('wrong password fails with WrongPasswordOrCorruptVault', () async {
      final file = await seal();
      expect(
        crypto.decrypt(file, 'wrong'),
        throwsA(isA<WrongPasswordOrCorruptVault>()),
      );
    });

    test('flipping any single byte is detected', () async {
      final file = await seal();
      // Sample positions across magic, header, nonce, ciphertext and tag.
      final positions = <int>{
        for (var i = 0; i < file.length; i += max(1, file.length ~/ 40)) i,
        file.length - 1,
      };
      for (final i in positions) {
        final bad = Uint8List.fromList(file)..[i] ^= 0x01;
        await expectLater(
          crypto.decrypt(bad, pw),
          throwsA(isA<VaultException>()),
          reason: 'byte $i',
        );
      }
    });

    test(
      'tampering with header KDF params is detected (header is AAD)',
      () async {
        final file = await seal();
        final hdrLen = ByteData.sublistView(file, 5, 9).getUint32(0);
        final hdr = utf8.decode(file.sublist(9, 9 + hdrLen));
        final tampered = hdr.replaceFirst('"iterations":1', '"iterations":2');
        expect(tampered, isNot(hdr));
        final out = BytesBuilder()
          ..add(file.sublist(0, 5))
          ..add(
            (ByteData(4)..setUint32(0, tampered.length)).buffer.asUint8List(),
          )
          ..add(utf8.encode(tampered))
          ..add(file.sublist(9 + hdrLen));
        expect(
          crypto.decrypt(out.toBytes(), pw),
          throwsA(isA<VaultException>()),
        );
      },
    );

    test('truncated files are rejected', () async {
      final file = await seal();
      for (final n in [0, 3, 8, 20, file.length - 1]) {
        expect(
          crypto.decrypt(file.sublist(0, n), pw),
          throwsA(isA<VaultException>()),
          reason: 'length $n',
        );
      }
    });
  });

  group('format validation', () {
    test('rejects bad magic with InvalidVaultFormat', () async {
      final file = await seal();
      final bad = Uint8List.fromList(file)..[0] = 0x00;
      expect(crypto.decrypt(bad, pw), throwsA(isA<InvalidVaultFormat>()));
    });

    test(
      'rejects an unsupported version with UnsupportedVaultVersion',
      () async {
        final file = await seal();
        final bad = Uint8List.fromList(file)..[4] = 99;
        expect(
          crypto.decrypt(bad, pw),
          throwsA(isA<UnsupportedVaultVersion>()),
        );
      },
    );

    test('rejects absurd KDF parameters (denial-of-service guard)', () {
      expect(
        () => const KdfParams(
          memoryKiB: 8 * 1024 * 1024,
          iterations: 1,
          parallelism: 1,
        ).validate(),
        throwsA(isA<InvalidVaultFormat>()),
      );
      expect(
        () => const KdfParams(
          memoryKiB: 64,
          iterations: 1000,
          parallelism: 1,
        ).validate(),
        throwsA(isA<InvalidVaultFormat>()),
      );
      expect(
        () => const KdfParams(
          memoryKiB: 4,
          iterations: 1,
          parallelism: 1,
        ).validate(),
        throwsA(isA<InvalidVaultFormat>()),
      );
    });

    test('empty password is refused', () {
      expect(() => crypto.encryptWithPassword(plain, ''), throwsArgumentError);
    });

    test('standard params meet the OWASP minimum (19 MiB, t>=2, p=1)', () {
      expect(KdfParams.standard.memoryKiB, greaterThanOrEqualTo(19 * 1024));
      expect(KdfParams.standard.iterations, greaterThanOrEqualTo(2));
    });
  });

  test('golden: a v1 vault written today must open forever', () async {
    // Fixture produced by tool/make_golden_vault.dart. If this fails, you broke
    // backwards compatibility with existing user vaults.
    final bytes = base64Decode(goldenVaultBase64);
    final r = await VaultCrypto(params: KdfParams.testOnly)
        .decrypt(Uint8List.fromList(bytes), 'golden-password');
    expect(utf8.decode(r.plaintext), 'kavach golden vault v1');
  });
}

/// Frozen output of tool/make_golden_vault.dart. Never regenerate for v1.
const goldenVaultBase64 =
    'S1ZDSAEAAACqeyJrZGYiOiJhcmdvbjJpZCIsIm1lbW9yeUtpQiI6NjQsIml0ZXJhdGlvbnMiOjEsInBhcmFsbGVsaXNtIjoxLCJzYWx0IjoiZm1jMGtBOTdKZERyZ0lDTWhpaU8ydz09IiwiY2lwaGVyIjoieGNoYWNoYTIwcG9seTEzMDUiLCJub25jZSI6Im9XWHN0ak9raUVrK1k5UmpSMWZ1elcrcyszTVZOUGkrIn3rUf2twhs93ZLs/WoH4163WYzQuUmgQP0r/VbvxdkAYpBDXne3Lg==';
