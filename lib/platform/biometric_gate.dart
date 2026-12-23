import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:local_auth/local_auth.dart';

import '../core/platform/gateways.dart';

/// Keeps the master password in the device's secure storage (Keychain /
/// Keystore) and releases it only after a successful biometric check.
///
/// The trade-off is stated in the settings screen: anyone who can enrol a
/// fingerprint or face on this device can open the vault. Turn it off if that
/// matters.
class DeviceBiometricGate implements BiometricGate {
  DeviceBiometricGate({
    LocalAuthentication? auth,
    FlutterSecureStorage? storage,
  }) : _auth = auth ?? LocalAuthentication(),
       _storage = storage ?? const FlutterSecureStorage();

  static const _key = 'kavach.master';
  final LocalAuthentication _auth;
  final FlutterSecureStorage _storage;

  @override
  Future<bool> get isAvailable async {
    try {
      if (!await _auth.isDeviceSupported()) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> get isEnabled async {
    try {
      return await _storage.containsKey(key: _key);
    } catch (_) {
      return false;
    }
  }

  Future<bool> _prompt(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: true,
      );
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> enable(String password) async {
    if (!await _prompt('Confirm to turn on biometric unlock')) return false;
    try {
      await _storage.write(key: _key, value: password);
      return true;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<void> disable() async {
    try {
      await _storage.delete(key: _key);
    } catch (_) {}
  }

  @override
  Future<String?> unlock() async {
    if (!await isEnabled) return null;
    if (!await _prompt('Unlock Kavach')) return null;
    try {
      return await _storage.read(key: _key);
    } catch (_) {
      return null;
    }
  }
}
