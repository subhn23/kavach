import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';

void main() {
  final salt = Uint8List.fromList(List.generate(16, (i) => i));

  test('an isolate derives exactly the same key as the main isolate', () async {
    final direct = VaultCrypto(params: KdfParams.testOnly);
    final offloaded = VaultCrypto(params: KdfParams.testOnly, useIsolate: true);
    final a = await direct.deriveKey('hunter2 hunter2', salt: salt);
    final b = await offloaded.deriveKey('hunter2 hunter2', salt: salt);
    expect(await b.key.extractBytes(), await a.key.extractBytes());
  });

  test('vaults are interchangeable between the two modes', () async {
    final direct = VaultCrypto(params: KdfParams.testOnly);
    final offloaded = VaultCrypto(params: KdfParams.testOnly, useIsolate: true);
    final data = Uint8List.fromList([1, 2, 3, 4, 5]);
    final file = await offloaded.encryptWithPassword(data, 'a long password');
    final opened = await direct.decrypt(file, 'a long password');
    expect(opened.plaintext, data);
    final file2 = await direct.encryptWithPassword(data, 'a long password');
    expect((await offloaded.decrypt(file2, 'a long password')).plaintext, data);
  });

  test('empty passwords and bad parameters still fail fast', () async {
    final c = VaultCrypto(useIsolate: true);
    expect(() => c.deriveKey(''), throwsArgumentError);
  });
}
