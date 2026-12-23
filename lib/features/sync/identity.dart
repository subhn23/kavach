import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

String hex(List<int> b) =>
    b.map((x) => x.toRadixString(16).padLeft(2, '0')).join();

bool sameBytes(List<int> a, List<int> b) {
  if (a.length != b.length) return false;
  var d = 0;
  for (var i = 0; i < a.length; i++) {
    d |= a[i] ^ b[i];
  }
  return d == 0;
}

/// Short, stable id for a public key: first 16 bytes of its SHA-256, in hex.
Future<String> keyId(List<int> publicKey) async =>
    hex((await Sha256().hash(publicKey)).bytes.sublist(0, 16));

/// This device's long-term X25519 key, kept inside the encrypted vault.
class DeviceIdentity {
  DeviceIdentity._(
    this.name,
    this._seed,
    this.keyPair,
    this.publicKey,
    this.id,
  );

  final String name;
  final Uint8List _seed;
  final SimpleKeyPair keyPair;
  final Uint8List publicKey;
  final String id;

  static Future<DeviceIdentity> generate(String name) {
    final r = Random.secure();
    return fromSeed(
      name,
      Uint8List.fromList(List.generate(32, (_) => r.nextInt(256))),
    );
  }

  static Future<DeviceIdentity> fromSeed(String name, Uint8List seed) async {
    final kp = await X25519().newKeyPairFromSeed(seed);
    final pub = Uint8List.fromList((await kp.extractPublicKey()).bytes);
    return DeviceIdentity._(name, seed, kp, pub, await keyId(pub));
  }

  DeviceIdentity renamed(String newName) =>
      DeviceIdentity._(newName, _seed, keyPair, publicKey, id);

  Future<Map<String, dynamic>> toJson() async => {
    'name': name,
    'seed': base64Encode(_seed),
  };

  static Future<DeviceIdentity> fromJson(Map<String, dynamic> j) =>
      fromSeed(j['name'] as String, base64Decode(j['seed'] as String));
}
