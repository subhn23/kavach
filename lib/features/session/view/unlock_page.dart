import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../core/platform/gateways.dart';
import '../bloc/session_bloc.dart';
import 'session_gate.dart';

class UnlockPage extends StatefulWidget {
  const UnlockPage({super.key, this.biometrics, this.notice});

  final BiometricGate? biometrics;
  final Widget? notice;

  @override
  State<UnlockPage> createState() => _UnlockPageState();
}

class _UnlockPageState extends State<UnlockPage> with WidgetsBindingObserver {
  final _password = TextEditingController();
  bool _empty = false;
  bool _bio = false;

  /// Device unlock exists here but is not set up yet.
  bool _canEnable = false;
  bool _enable = false;
  bool _prompting = false;
  bool _wasAway = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Locked because the app went to the background: ask on the way back.
    final life = WidgetsBinding.instance.lifecycleState;
    _wasAway = life != null && life != AppLifecycleState.resumed;
    _load();
    _password.addListener(() {
      if (_empty && _password.text.isNotEmpty) setState(() => _empty = false);
    });
  }

  Future<void> _load() async {
    final gate = widget.biometrics;
    if (gate == null) return;
    final enabled = await gate.isEnabled;
    final available = enabled || await gate.isAvailable;
    if (!mounted) return;
    setState(() {
      _bio = enabled;
      _canEnable = !enabled && available;
    });
    _autoPrompt();
  }

  /// Asks for fingerprint or PIN without a tap, unless the user just locked.
  /// A request from another app (autofill) always asks.
  void _autoPrompt() {
    final life = WidgetsBinding.instance.lifecycleState;
    if (!_bio || (life != null && life != AppLifecycleState.resumed)) return;
    final s = context.read<SessionBloc>().state;
    if (s.busy || (s.lockedByUser && widget.notice == null)) return;
    _useBiometrics();
  }

  // Coming back to the app asks again. The system prompt itself can pause the
  // app, so that does not count, or cancelling would loop.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.paused && !_prompting) _wasAway = true;
    if (state == AppLifecycleState.resumed && _wasAway) {
      _wasAway = false;
      _autoPrompt();
    }
  }

  @override
  void didUpdateWidget(UnlockPage old) {
    super.didUpdateWidget(old);
    if (old.notice == null && widget.notice != null) _autoPrompt();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _password.dispose();
    super.dispose();
  }

  Future<void> _useBiometrics() async {
    if (_prompting) return;
    _prompting = true;
    final bloc = context.read<SessionBloc>();
    try {
      final pw = await widget.biometrics?.unlock();
      if (pw != null && mounted) bloc.add(SessionEvent.unlockRequested(pw));
    } finally {
      _prompting = false;
    }
  }

  void _submit() {
    final pw = _password.text;
    if (pw.isEmpty) {
      setState(() => _empty = true);
      return;
    }
    final bloc = context.read<SessionBloc>();
    final gate = widget.biometrics;
    if (_enable && gate != null) {
      // This page is gone once unlocked, so the follow-up does not use it.
      bloc.stream.firstWhere((s) => !s.busy).then((s) async {
        if (s.status == SessionStatus.unlocked) await gate.enable(pw);
      }, onError: (_) {});
    }
    bloc.add(SessionEvent.unlockRequested(pw));
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final s = context.watch<SessionBloc>().state;
    final fieldError = _empty
        ? 'Enter your master password'
        : s.error == SessionError.wrongPassword
        ? 'Wrong password'
        : null;
    final banner = switch (s.error) {
      SessionError.corruptVault => (
        'This vault cannot be opened',
        'The file is damaged and cannot be opened. Restore a backup to continue.',
      ),
      SessionError.ioFailure => (
        'Could not read the vault file',
        'Check that the storage is available, then try again.',
      ),
      SessionError.alreadyExists => (
        'A vault already exists',
        'Enter its password to open it. Nothing was overwritten.',
      ),
      _ => null,
    };
    return AuthFrame(
      title: 'Unlock Kavach',
      children: [
        if (widget.notice != null) ...[
          widget.notice!,
          const SizedBox(height: SuSpace.s4),
        ],
        if (banner != null) ...[
          SuNotification(
            status: SuStatus.error,
            title: banner.$1,
            message: banner.$2,
          ),
          const SizedBox(height: SuSpace.s4),
        ],
        SuTextField(
          key: const Key('unlock-password'),
          controller: _password,
          label: 'Master password',
          obscure: true,
          autofocus: true,
          enabled: !s.busy,
          errorText: fieldError,
          textInputAction: TextInputAction.done,
          onSubmitted: (_) => s.busy ? null : _submit(),
        ),
        if (s.failedAttempts >= 2) ...[
          const SizedBox(height: SuSpace.s2),
          Text('${s.failedAttempts} failed attempts', style: SuType.caption(c)),
        ],
        if (_canEnable) ...[
          const SizedBox(height: SuSpace.s3),
          SuSwitchTile(
            key: const Key('unlock-enable-device'),
            label: 'Next time, use fingerprint or screen lock',
            value: _enable,
            onChanged: (v) => setState(() => _enable = v),
          ),
        ],
        const SizedBox(height: SuSpace.s4),
        SuButton(
          key: const Key('unlock-submit'),
          label: 'Unlock',
          icon: LucideIcons.lockOpen,
          onPressed: s.busy ? null : _submit,
        ),
        if (_bio) ...[
          const SizedBox(height: SuSpace.s3),
          SuButton(
            key: const Key('unlock-biometric'),
            label: 'Use fingerprint or screen lock',
            icon: LucideIcons.fingerprint,
            kind: SuButtonKind.tertiary,
            onPressed: s.busy ? null : _useBiometrics,
          ),
        ],
        if (s.busy) ...[
          const SizedBox(height: SuSpace.s4),
          Row(
            children: [
              const SuSpinner(),
              const SizedBox(width: SuSpace.s3),
              Text('Unlocking…', style: SuType.subtle(c)),
            ],
          ),
        ],
      ],
    );
  }
}
