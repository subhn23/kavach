import 'dart:async';

/// Locks the vault after a period without activity, and optionally as soon as
/// the app goes to the background.
class AutoLock {
  AutoLock({
    required this.onLock,
    this._idle = Duration.zero,
    this._lockOnBackground = true,
  });

  final void Function() onLock;
  Duration _idle;
  bool _lockOnBackground;
  Timer? _timer;
  bool _active = false;

  /// Starts (or restarts) watching. Call when the vault is unlocked.
  void start() {
    _active = true;
    _arm();
  }

  /// Call on every pointer or key event.
  void touch() {
    if (_active) _arm();
  }

  void backgrounded() {
    if (_active && _lockOnBackground) _fire();
  }

  void configure({required Duration idle, required bool lockOnBackground}) {
    _idle = idle;
    _lockOnBackground = lockOnBackground;
    if (_active) _arm();
  }

  void _arm() {
    _timer?.cancel();
    if (_idle <= Duration.zero) return;
    _timer = Timer(_idle, _fire);
  }

  void _fire() {
    if (!_active) return;
    _active = false;
    _timer?.cancel();
    onLock();
  }

  void dispose() {
    _active = false;
    _timer?.cancel();
  }
}
