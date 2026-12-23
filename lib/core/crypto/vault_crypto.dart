import 'dart:convert';
import 'dart:isolate';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

import 'errors.dart';
import 'kdf_params.dart';

/// A key derived from the master password plus the parameters/salt that
/// produced it. Keeping this in memory lets us save without re-running Argon2.
class DerivedKey {
  DerivedKey(this.key, this.params, this.salt);
  final SecretKey key;
  final KdfParams params;
  final Uint8List salt;

  void destroy() {
    if (key is SecretKeyData) (key as SecretKeyData).destroy();
  }
}

class VaultHeader {
  const VaultHeader(this.params, this.salt, this.nonce);
  final KdfParams params;
  final Uint8List salt;
  final Uint8List nonce;
}

/// Vault file format v1:
///
///     "KVCH" | version(1) | headerLen(u32 BE) | header JSON | ciphertext | tag(16)
///
/// The whole prefix (magic .. header) is the AEAD associated data, so any
/// modification of it, including the KDF parameters, fails authentication.
/// Cipher: XChaCha20-Poly1305. KDF: Argon2id.
class VaultCrypto {
  /// With [useIsolate], Argon2 runs on a background isolate so the UI stays
  /// responsive. The result is identical either way.
  VaultCrypto({
    this._params = KdfParams.standard,
    Random? random,
    this._useIsolate = false,
  }) : _random = random ?? Random.secure();

  final bool _useIsolate;
  final KdfParams _params;

  /// The parameters new vaults are written with.
  KdfParams get targetParams => _params;
  final Random _random;

  static const _magic = [0x4B, 0x56, 0x43, 0x48]; // "KVCH"
  static const version = 1;
  static const _prefixLen = 9;
  static const _maxHeaderLen = 4096;
  static const _saltLen = 16;
  static const _nonceLen = 24;
  static const _tagLen = 16;

  final _cipher = Xchacha20.poly1305Aead();

  Uint8List _randomBytes(int n) =>
      Uint8List.fromList(List.generate(n, (_) => _random.nextInt(256)));

  static Future<SecretKey> _argon(
    String password,
    Uint8List salt,
    KdfParams p,
  ) => Argon2id(
    memory: p.memoryKiB,
    iterations: p.iterations,
    parallelism: p.parallelism,
    hashLength: 32,
  ).deriveKeyFromPassword(password: password, nonce: salt);

  static Future<List<int>> _argonBytes(
    String password,
    Uint8List salt,
    KdfParams p,
  ) async => (await _argon(password, salt, p)).extractBytes();

  Future<DerivedKey> deriveKey(
    String password, {
    KdfParams? params,
    Uint8List? salt,
  }) async {
    if (password.isEmpty) {
      throw ArgumentError.value(password, 'password', 'must not be empty');
    }
    final p = params ?? _params
      ..validate();
    p.validate();
    final s = salt ?? _randomBytes(_saltLen);
    if (!_useIsolate) {
      return DerivedKey(await _argon(password, s, p), p, s);
    }
    // Key derivation is deliberately heavy; keep it off the UI thread.
    final bytes = await Isolate.run(() => _argonBytes(password, s, p));
    return DerivedKey(SecretKey(bytes), p, s);
  }

  Future<Uint8List> encryptWithPassword(
    Uint8List plaintext,
    String password,
  ) async => encrypt(plaintext, await deriveKey(password));

  /// Encrypts with a fresh random nonce every time.
  Future<Uint8List> encrypt(Uint8List plaintext, DerivedKey dk) async {
    final nonce = _randomBytes(_nonceLen);
    final header = Uint8List.fromList(
      utf8.encode(
        jsonEncode({
          'kdf': 'argon2id',
          'memoryKiB': dk.params.memoryKiB,
          'iterations': dk.params.iterations,
          'parallelism': dk.params.parallelism,
          'salt': base64Encode(dk.salt),
          'cipher': 'xchacha20poly1305',
          'nonce': base64Encode(nonce),
        }),
      ),
    );
    final prefix = BytesBuilder()
      ..add(_magic)
      ..addByte(version)
      ..add((ByteData(4)..setUint32(0, header.length)).buffer.asUint8List())
      ..add(header);
    final aad = prefix.toBytes();
    final box = await _cipher.encrypt(
      plaintext,
      secretKey: dk.key,
      nonce: nonce,
      aad: aad,
    );
    return (BytesBuilder()
          ..add(aad)
          ..add(box.cipherText)
          ..add(box.mac.bytes))
        .toBytes();
  }

  /// Parses and validates the header without touching the password.
  VaultHeader readHeader(Uint8List file) => _parse(file).header;

  Future<({Uint8List plaintext, DerivedKey key})> decrypt(
    Uint8List file,
    String password,
  ) async {
    final parsed = _parse(file);
    final dk = await deriveKey(
      password,
      params: parsed.header.params,
      salt: parsed.header.salt,
    );
    try {
      final clear = await _cipher.decrypt(
        SecretBox(
          parsed.cipherText,
          nonce: parsed.header.nonce,
          mac: Mac(parsed.tag),
        ),
        secretKey: dk.key,
        aad: parsed.aad,
      );
      return (plaintext: Uint8List.fromList(clear), key: dk);
    } on SecretBoxAuthenticationError {
      dk.destroy();
      throw const WrongPasswordOrCorruptVault();
    }
  }

  ({VaultHeader header, Uint8List aad, Uint8List cipherText, Uint8List tag})
  _parse(Uint8List f) {
    if (f.length < _prefixLen) {
      throw const InvalidVaultFormat('File too short');
    }
    for (var i = 0; i < _magic.length; i++) {
      if (f[i] != _magic[i]) {
        throw const InvalidVaultFormat('Not a Kavach vault');
      }
    }
    if (f[4] != version) throw UnsupportedVaultVersion(f[4]);
    final hdrLen = ByteData.sublistView(f, 5, 9).getUint32(0);
    if (hdrLen == 0 || hdrLen > _maxHeaderLen) {
      throw const InvalidVaultFormat('Bad header length');
    }
    final bodyStart = _prefixLen + hdrLen;
    if (f.length < bodyStart + _tagLen) {
      throw const InvalidVaultFormat('File truncated');
    }
    try {
      final h = jsonDecode(
        utf8.decode(f.sublist(_prefixLen, bodyStart)),
      ) as Map<String, dynamic>;
      if (h['kdf'] != 'argon2id' || h['cipher'] != 'xchacha20poly1305') {
        throw const InvalidVaultFormat('Unsupported algorithms');
      }
      final params = KdfParams(
        memoryKiB: h['memoryKiB'] as int,
        iterations: h['iterations'] as int,
        parallelism: h['parallelism'] as int,
      )..validate();
      final salt = base64Decode(h['salt'] as String);
      final nonce = base64Decode(h['nonce'] as String);
      if (salt.length != _saltLen || nonce.length != _nonceLen) {
        throw const InvalidVaultFormat('Bad salt or nonce length');
      }
      return (
        header: VaultHeader(params, salt, nonce),
        aad: Uint8List.sublistView(f, 0, bodyStart),
        cipherText: Uint8List.sublistView(f, bodyStart, f.length - _tagLen),
        tag: Uint8List.sublistView(f, f.length - _tagLen),
      );
    } on VaultException {
      rethrow;
    } catch (_) {
      throw const InvalidVaultFormat('Corrupt header');
    }
  }
}
