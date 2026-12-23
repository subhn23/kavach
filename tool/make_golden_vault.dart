// Prints the base64 of a v1 vault for the golden test.
// Run only when intentionally freezing a NEW format version:
//   dart run tool/make_golden_vault.dart
import 'dart:convert';
import 'dart:typed_data';

import 'package:kavach/core/crypto/kdf_params.dart';
import 'package:kavach/core/crypto/vault_crypto.dart';

Future<void> main() async {
  final crypto = VaultCrypto(params: KdfParams.testOnly);
  final file = await crypto.encryptWithPassword(
    Uint8List.fromList(utf8.encode('kavach golden vault v1')),
    'golden-password',
  );
  // ignore: avoid_print
  print(base64Encode(file));
}
