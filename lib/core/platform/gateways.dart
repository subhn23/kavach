import 'package:flutter/widgets.dart';

import 'dart:typed_data';

/// Opening and saving files. Real implementations differ by platform
/// (save dialog on desktop, share sheet on mobile); tests use a fake.
abstract interface class FileGateway {
  /// Lets the user pick a file; null if they cancel.
  Future<({String name, Uint8List bytes})?> pick();

  /// Offers [bytes] to the user as a file called [name].
  Future<void> save(String name, Uint8List bytes);

  /// A folder chosen by the user, or null (cancelled or unsupported).
  Future<String?> pickDirectory();
}

class NoFiles implements FileGateway {
  const NoFiles();
  @override
  Future<({String name, Uint8List bytes})?> pick() async => null;
  @override
  Future<void> save(String name, Uint8List bytes) async {}
  @override
  Future<String?> pickDirectory() async => null;
}

/// Unlock with a fingerprint or face. The master password is kept in the
/// operating system's secure storage, released only after biometrics succeed.
abstract interface class BiometricGate {
  Future<bool> get isAvailable;
  Future<bool> get isEnabled;

  /// Stores [password] behind biometrics. Returns false if it could not.
  Future<bool> enable(String password);
  Future<void> disable();

  /// Prompts the user; returns the stored password or null if refused.
  Future<String?> unlock();

  /// Completes when the system check now on screen is over; null if none is.
  /// The check covers the app (the PIN screen on Android), which must not be
  /// mistaken for the user leaving.
  Future<void>? get activePrompt;
}

class NoBiometrics implements BiometricGate {
  const NoBiometrics();
  @override
  Future<void>? get activePrompt => null;
  @override
  Future<bool> get isAvailable async => false;
  @override
  Future<bool> get isEnabled async => false;
  @override
  Future<bool> enable(String password) async => false;
  @override
  Future<void> disable() async {}
  @override
  Future<String?> unlock() async => null;
}

/// Hides the app from screenshots and the task switcher while secrets show.
abstract interface class ScreenGuard {
  Future<void> setSecure(bool secure);
}

class NoScreenGuard implements ScreenGuard {
  const NoScreenGuard();
  @override
  Future<void> setSecure(bool secure) async {}
}

/// Scans a QR code with the camera. Null when the device has none or the user
/// backs out.
abstract interface class QrScanner {
  Future<String?> scan(BuildContext context);
}

/// The app's icon on the home screen, where the system allows changing it.
abstract interface class LauncherIcon {
  /// Matches the icon to an accent colour preset.
  Future<void> use(String accentId);
}

class NoLauncherIcon implements LauncherIcon {
  const NoLauncherIcon();
  @override
  Future<void> use(String accentId) async {}
}
