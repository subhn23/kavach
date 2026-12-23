import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/features/transfer/chromium_import.dart';

final _iv = Uint8List.fromList(List.filled(16, 0x20));

/// Encrypts like Chromium on macOS so we can test the reader against it.
Future<Uint8List> chromiumBlob(
  String plaintext,
  SecretKey key, {
  String prefix = 'v10',
  List<int> leading = const [],
}) async {
  final aes = AesCbc.with128bits(macAlgorithm: MacAlgorithm.empty);
  final box = await aes.encrypt(
    [...leading, ...utf8.encode(plaintext)],
    secretKey: key,
    nonce: _iv,
  );
  return Uint8List.fromList([...ascii.encode(prefix), ...box.cipherText]);
}

void main() {
  test('deriveKey is deterministic and 16 bytes', () async {
    final a = await ChromiumCrypto.deriveKey('peanuts');
    final b = await ChromiumCrypto.deriveKey('peanuts');
    expect(await a.extractBytes(), await b.extractBytes());
    expect((await a.extractBytes()).length, 16);
    final c = await ChromiumCrypto.deriveKey('different');
    expect(await c.extractBytes(), isNot(await a.extractBytes()));
  });

  test('round-trips a v10 password', () async {
    final key = await ChromiumCrypto.deriveKey('safe-storage-pw');
    final blob = await chromiumBlob('s3cr3t!', key);
    expect(await ChromiumCrypto.decryptValue(blob, key), 's3cr3t!');
  });

  test('handles a 32-byte hash prefix on the plaintext', () async {
    final key = await ChromiumCrypto.deriveKey('k');
    // 0xFF makes the whole plaintext invalid UTF-8, forcing the sublist(32) path.
    final leading = List<int>.generate(32, (i) => i == 0 ? 0xFF : i);
    final blob = await chromiumBlob('hunter2', key, leading: leading);
    expect(await ChromiumCrypto.decryptValue(blob, key), 'hunter2');
  });

  test('wrong key does not decrypt to the secret', () async {
    final key = await ChromiumCrypto.deriveKey('right');
    final wrong = await ChromiumCrypto.deriveKey('wrong');
    final blob = await chromiumBlob('s3cr3t!', key);
    expect(await ChromiumCrypto.decryptValue(blob, wrong), isNot('s3cr3t!'));
  });

  test('rejects unknown prefixes, short and empty blobs', () async {
    final key = await ChromiumCrypto.deriveKey('k');
    expect(await ChromiumCrypto.decryptValue(Uint8List(0), key), isNull);
    expect(
      await ChromiumCrypto.decryptValue(Uint8List.fromList([1, 2]), key),
      isNull,
    );
    final dpapi = await chromiumBlob('x', key, prefix: 'v20');
    expect(await ChromiumCrypto.decryptValue(dpapi, key), isNull);
  });

  test('NoBrowserCredentials is inert', () async {
    const r = NoBrowserCredentials();
    expect(r.isSupported, isFalse);
    expect(await r.detect(), isEmpty);
    expect(() => r.read('edge'), throwsA(isA<BrowserImportException>()));
  });
}
