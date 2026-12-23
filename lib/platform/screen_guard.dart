import 'dart:io' show Platform;

import 'package:flutter/services.dart';

import '../core/platform/gateways.dart';

/// Blocks screenshots, screen recording and the recent-apps thumbnail while the
/// vault is open. Android sets `FLAG_SECURE` (see MainActivity); other
/// platforms have no equivalent here and the call is a no-op.
class PlatformScreenGuard implements ScreenGuard {
  static const _channel = MethodChannel('dev.kavach/screen');

  @override
  Future<void> setSecure(bool secure) async {
    if (!Platform.isAndroid) return;
    try {
      await _channel.invokeMethod<void>('setSecure', secure);
    } on PlatformException {
      // Best effort.
    } on MissingPluginException {
      // Best effort.
    }
  }
}
