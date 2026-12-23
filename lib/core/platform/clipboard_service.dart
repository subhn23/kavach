import 'dart:async';

import 'package:flutter/services.dart';

abstract interface class ClipboardApi {
  Future<String?> read();
  Future<void> write(String text);
  Future<void> clear();
}

class SystemClipboard implements ClipboardApi {
  @override
  Future<String?> read() async => (await Clipboard.getData('text/plain'))?.text;

  @override
  Future<void> write(String text) =>
      Clipboard.setData(ClipboardData(text: text));

  @override
  Future<void> clear() => Clipboard.setData(const ClipboardData(text: ''));
}

/// Copies secrets and removes them again after a delay, but only if the
/// clipboard still holds what we put there.
class ClipboardService {
  ClipboardService(this._api);
  final ClipboardApi _api;
  Timer? _timer;
  String? _ours;

  Future<void> copy(String text, {required Duration clearAfter}) async {
    _timer?.cancel();
    await _api.write(text);
    _ours = text;
    if (clearAfter > Duration.zero) {
      _timer = Timer(clearAfter, clearNow);
    }
  }

  void dispose() => _timer?.cancel();

  Future<void> clearNow() async {
    _timer?.cancel();
    final ours = _ours;
    if (ours == null) return;
    _ours = null;
    try {
      if (await _api.read() == ours) await _api.clear();
    } catch (_) {
      // clipboard unavailable (e.g. app in background on some platforms)
    }
  }
}
