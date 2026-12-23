import 'package:flutter/services.dart' show TextInputAction;
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../bloc/session_bloc.dart';
import '../domain/master_password_policy.dart';
import 'session_gate.dart';

class CreateVaultPage extends StatefulWidget {
  const CreateVaultPage({super.key});

  @override
  State<CreateVaultPage> createState() => _CreateVaultPageState();
}

class _CreateVaultPageState extends State<CreateVaultPage> {
  final _password = TextEditingController();
  final _confirm = TextEditingController();
  bool _ack = false;
  MasterPasswordIssue? _issue;

  @override
  void initState() {
    super.initState();
    _password.addListener(_edited);
    _confirm.addListener(_edited);
  }

  void _edited() => setState(() => _issue = null);

  @override
  void dispose() {
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final issue = MasterPasswordPolicy.check(_password.text, _confirm.text);
    if (issue != null) {
      setState(() => _issue = issue);
      return;
    }
    context.read<SessionBloc>().add(
      SessionEvent.createRequested(_password.text),
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final s = context.watch<SessionBloc>().state;
    final strength = MasterPasswordPolicy.strength(_password.text);
    final issue =
        _issue ??
        (s.error == SessionError.weakPassword
            ? MasterPasswordIssue.tooWeak
            : null);
    final strengthColor = switch (strength.level) {
      0 || 1 => c.negative,
      2 => c.notice,
      _ => c.positive,
    };
    return AuthFrame(
      title: 'Create your vault',
      subtitle:
          'Your master password encrypts everything on this device. Choose '
          'a long phrase that only you know.',
      children: [
        const SuNotification(
          status: SuStatus.warning,
          title: 'No recovery',
          message:
              'If you forget this password your vault cannot be recovered. '
              'Nobody can reset it for you.',
        ),
        const SizedBox(height: SuSpace.s4),
        SuTextField(
          key: const Key('create-password'),
          controller: _password,
          label: 'Master password',
          obscure: true,
          enabled: !s.busy,
          helper: 'Minimum ${MasterPasswordPolicy.minLength} characters',
          errorText: switch (issue) {
            MasterPasswordIssue.tooShort =>
              'Use at least ${MasterPasswordPolicy.minLength} characters',
            MasterPasswordIssue.tooWeak =>
              'Too easy to guess. Try a longer phrase of unrelated words.',
            _ => null,
          },
          textInputAction: TextInputAction.next,
        ),
        if (_password.text.isNotEmpty) ...[
          const SizedBox(height: SuSpace.s3),
          SuMeter(segments: 4, filled: strength.level, color: strengthColor),
          const SizedBox(height: SuSpace.s2),
          Text(
            '${strength.label} · ${strength.bits.round()} bits',
            key: const Key('create-strength'),
            style: SuType.subtle(c).copyWith(color: strengthColor),
          ),
        ],
        const SizedBox(height: SuSpace.s4),
        SuTextField(
          key: const Key('create-confirm'),
          controller: _confirm,
          label: 'Confirm master password',
          obscure: true,
          enabled: !s.busy,
          errorText: issue == MasterPasswordIssue.mismatch
              ? 'Passwords do not match'
              : null,
          onSubmitted: (_) => _ack && !s.busy ? _submit() : null,
        ),
        const SizedBox(height: SuSpace.s3),
        SuCheckbox(
          key: const Key('create-ack'),
          label:
              'I understand my vault cannot be recovered if I forget this '
              'password',
          value: _ack,
          onChanged: s.busy ? null : (v) => setState(() => _ack = v),
        ),
        const SizedBox(height: SuSpace.s4),
        if (s.error == SessionError.ioFailure) ...[
          const SuNotification(
            status: SuStatus.error,
            title: 'Could not save the vault',
            message: 'Check that there is free space and try again.',
          ),
          const SizedBox(height: SuSpace.s4),
        ],
        SuButton(
          key: const Key('create-submit'),
          label: 'Create vault',
          icon: LucideIcons.arrowRight,
          onPressed: _ack && !s.busy ? _submit : null,
        ),
        if (s.busy) ...[
          const SizedBox(height: SuSpace.s4),
          Row(
            children: [
              const SuSpinner(),
              const SizedBox(width: SuSpace.s3),
              Expanded(
                child: Text(
                  'Creating vault… this takes a moment on purpose.',
                  style: SuType.subtle(c),
                ),
              ),
            ],
          ),
        ],
      ],
    );
  }
}
