import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../core/platform/gateways.dart';
import '../bloc/session_bloc.dart';
import 'create_vault_page.dart';
import 'unlock_page.dart';
import '../../../app/kavach_mark.dart';

/// Shows [child] only while the vault is unlocked. Otherwise shows the create
/// or unlock screen, so nothing from the vault can render while locked.
class SessionGate extends StatelessWidget {
  const SessionGate({
    super.key,
    required this.child,
    this.biometrics,
    this.lockedNotice,
  });

  /// Shown on the unlock screen, e.g. why the user is being asked.
  final Widget? lockedNotice;

  final Widget child;

  /// If set and enabled, the unlock screen offers fingerprint or face unlock.
  final BiometricGate? biometrics;

  @override
  Widget build(BuildContext context) => BlocBuilder<SessionBloc, SessionState>(
    builder: (context, s) => switch (s.status) {
      SessionStatus.checking when s.error != null => const _ReadError(),
      SessionStatus.checking => const Center(child: SuSpinner(size: 32)),
      SessionStatus.noVault => const CreateVaultPage(key: ValueKey('create')),
      SessionStatus.locked => UnlockPage(
        key: const ValueKey('unlock'),
        biometrics: biometrics,
        notice: lockedNotice,
      ),
      SessionStatus.unlocked => child,
    },
  );
}

class _ReadError extends StatelessWidget {
  const _ReadError();

  @override
  Widget build(BuildContext context) => AuthFrame(
    title: 'Vault unavailable',
    children: [
      const SuNotification(
        status: SuStatus.error,
        title: 'Could not read the vault file',
        message: 'Check that the storage is available, then try again.',
      ),
      const SizedBox(height: SuSpace.s4),
      SuButton(
        key: const Key('gate-retry'),
        label: 'Retry',
        onPressed: () =>
            context.read<SessionBloc>().add(const SessionEvent.started()),
      ),
    ],
  );
}

/// Shared frame for the create, unlock and error screens.
class AuthFrame extends StatelessWidget {
  const AuthFrame({
    super.key,
    required this.title,
    this.subtitle,
    required this.children,
  });

  final String title;
  final String? subtitle;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    // Leave room for the on-screen keyboard so the password field stays
    // visible (there is no Material Scaffold doing this for us).
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(SuSpace.s5),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 440),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Row(
                    children: [
                      KavachMark(size: 28, color: c.accent),
                      const SizedBox(width: SuSpace.s3),
                      Text('Kavach', style: SuType.heading(c)),
                    ],
                  ),
                  const SizedBox(height: SuSpace.s6),
                  Text(title, style: SuType.title(c)),
                  if (subtitle != null) ...[
                    const SizedBox(height: SuSpace.s2),
                    Text(subtitle!, style: SuType.subtle(c)),
                  ],
                  const SizedBox(height: SuSpace.s5),
                  ...children,
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
