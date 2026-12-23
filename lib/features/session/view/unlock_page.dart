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

class _UnlockPageState extends State<UnlockPage> {
  final _password = TextEditingController();
  bool _empty = false;
  bool _bio = false;

  @override
  void initState() {
    super.initState();
    widget.biometrics?.isEnabled.then((v) {
      if (mounted && v) setState(() => _bio = true);
    });
    _password.addListener(() {
      if (_empty && _password.text.isNotEmpty) setState(() => _empty = false);
    });
  }

  @override
  void dispose() {
    _password.dispose();
    super.dispose();
  }

  Future<void> _useBiometrics() async {
    final bloc = context.read<SessionBloc>();
    final pw = await widget.biometrics?.unlock();
    if (pw != null && mounted) bloc.add(SessionEvent.unlockRequested(pw));
  }

  void _submit() {
    if (_password.text.isEmpty) {
      setState(() => _empty = true);
      return;
    }
    context.read<SessionBloc>().add(
      SessionEvent.unlockRequested(_password.text),
    );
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
            label: 'Use fingerprint or face',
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
