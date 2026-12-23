import 'dart:convert';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

/// Reads logins straight out of a Chromium browser (Edge, Chrome, Brave) on
/// this machine, so the user does not have to export a plain-text CSV.
///
/// On macOS each password in the browser's "Login Data" SQLite file is
/// AES-128-CBC encrypted. The key is PBKDF2(HMAC-SHA1) of a random password the
/// browser keeps in the login Keychain (`<Browser> Safe Storage`). Reading that
/// Keychain item asks the user for permission (a system prompt) — the consent
/// gate for this feature. [ChromiumCrypto] is the pure, testable core; the
/// Keychain and SQLite access live behind [BrowserCredentialReader].
abstract final class ChromiumCrypto {
  // The Chromium-on-macOS constants. They are fixed in the browser source.
  static const _salt = 'saltysalt';
  static const _iterations = 1003;
  static const _keyBits = 128;
  static final _iv = Uint8List.fromList(List.filled(16, 0x20)); // 16 spaces

  /// Derives the 16-byte AES key from the browser's Safe Storage password.
  static Future<SecretKey> deriveKey(String safeStoragePassword) async {
    final pbkdf2 = Pbkdf2(
      macAlgorithm: Hmac.sha1(),
      iterations: _iterations,
      bits: _keyBits,
    );
    return pbkdf2.deriveKey(
      secretKey: SecretKey(utf8.encode(safeStoragePassword)),
      nonce: utf8.encode(_salt),
    );
  }

  /// Decrypts one `password_value` blob. Returns null if the blob is empty,
  /// not in a format we handle, or cannot be decrypted with [key].
  static Future<String?> decryptValue(Uint8List blob, SecretKey key) async {
    if (blob.length < 3) return null;
    final prefix = ascii.decode(blob.sublist(0, 3), allowInvalid: true);
    // v10 (and v11) are the macOS/Linux Keychain scheme. Anything else — e.g.
    // Windows DPAPI blobs or newer app-bound schemes — we cannot read here.
    if (prefix != 'v10' && prefix != 'v11') return null;
    final cipher = blob.sublist(3);
    if (cipher.isEmpty || cipher.length % 16 != 0) return null;
    final aes = AesCbc.with128bits(macAlgorithm: MacAlgorithm.empty);
    List<int> clear;
    try {
      clear = await aes.decrypt(
        SecretBox(cipher, nonce: _iv, mac: Mac.empty),
        secretKey: key,
      );
    } catch (_) {
      return null;
    }
    // Some recent Chromium builds prepend a 32-byte SHA-256 of the origin to
    // the plaintext. Decode as UTF-8; if that fails, retry past 32 bytes.
    try {
      return utf8.decode(clear);
    } on FormatException {
      if (clear.length > 32) {
        try {
          return utf8.decode(clear.sublist(32));
        } catch (_) {}
      }
      return null;
    }
  }
}

/// One decrypted login read from a browser.
class ImportedLogin {
  const ImportedLogin({
    required this.url,
    required this.username,
    required this.password,
  });
  final String url;
  final String username;
  final String password;
}

/// A browser found installed on this machine, with how many logins it holds.
class DetectedBrowser {
  const DetectedBrowser({
    required this.id,
    required this.label,
    required this.loginCount,
  });
  final String id;
  final String label;
  final int loginCount;
}

class BrowserReadResult {
  const BrowserReadResult(this.logins, {this.failed = 0});

  /// Logins that decrypted and had a password.
  final List<ImportedLogin> logins;

  /// Rows that could not be decrypted (e.g. an unreadable format).
  final int failed;
}

class BrowserImportException implements Exception {
  const BrowserImportException(this.message);
  final String message;
  @override
  String toString() => message;
}

/// Finds and reads logins from installed browsers. Only macOS has a real
/// implementation; everywhere else this is [NoBrowserCredentials].
abstract interface class BrowserCredentialReader {
  bool get isSupported;

  /// Chromium browsers installed on this machine that hold at least one login.
  Future<List<DetectedBrowser>> detect();

  /// Reads and decrypts the logins from [browserId]. Throws
  /// [BrowserImportException] with a user-facing message on failure (for
  /// example if the user denies Keychain access).
  Future<BrowserReadResult> read(String browserId);
}

class NoBrowserCredentials implements BrowserCredentialReader {
  const NoBrowserCredentials();
  @override
  bool get isSupported => false;
  @override
  Future<List<DetectedBrowser>> detect() async => const [];
  @override
  Future<BrowserReadResult> read(String browserId) async =>
      throw const BrowserImportException(
        'Reading browser passwords is only supported on macOS.',
      );
}
