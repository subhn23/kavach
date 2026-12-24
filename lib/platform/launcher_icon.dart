import 'dart:io' show Platform;

import 'package:flutter/services.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../core/platform/gateways.dart';

/// Android ships one launcher icon per accent preset (see `LauncherIcons.kt`)
/// and switches to the chosen one once the app is left. A custom colour has no
/// icon of its own and gets the default.
class PlatformLauncherIcon implements LauncherIcon {
  const PlatformLauncherIcon({this.isAndroid});

  /// Overridden in tests.
  final bool? isAndroid;

  static const _channel = MethodChannel('dev.kavach/launcher_icon');

  @override
  Future<void> use(String accentId) async {
    if (!(isAndroid ?? Platform.isAndroid)) return;
    try {
      await _channel.invokeMethod<void>(
        'set',
        SuAccents.byId(accentId)?.id ?? SuAccents.cobalt.id,
      );
    } on PlatformException {
      // Cosmetic only.
    } on MissingPluginException {
      // Cosmetic only.
    }
  }
}
