import 'dart:typed_data';
import 'dart:convert';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../session/domain/master_password_policy.dart';
import '../bloc/vault_bloc.dart';
import '../domain/vault_entry.dart';
import 'copy_helper.dart';
import 'rotate_dialog.dart';
import 'expiry_label.dart';
import 'totp_code_view.dart';

class EntryDetail extends StatefulWidget {
  const EntryDetail({
    super.key,
    required this.entry,
    required this.onBack,
    required this.onEdit,
  });

  final VaultEntry entry;
  final VoidCallback onBack;
  final VoidCallback onEdit;

  @override
  State<EntryDetail> createState() => _EntryDetailState();
}

class _EntryDetailState extends State<EntryDetail> {
  bool _revealPassword = false;
  bool _revealCodes = false;

  VaultEntry get e => widget.entry;

  void _save(VaultEntry updated) =>
      context.read<VaultBloc>().add(VaultEvent.saved(updated));

  Future<void> _delete() async {
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Delete ${e.title}?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('confirm-delete'),
            label: 'Delete',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: const Text(
          'This removes it from this device. If you sync or back up, '
          'other copies are removed the next time they sync.',
        ),
      ),
    );
    if (ok == true && mounted) {
      context.read<VaultBloc>().add(VaultEvent.deleted(e.id));
    }
  }

  Future<void> _rotate() => rotateEntry(context, e);

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final now = context.read<AppServices>().clock();
    final expiry = expiryText(e, now);
    final status = e.expiryStatus(now);
    final compact = !WindowSize.of(context).isAtLeast(WindowSize.expanded);
    final strength = MasterPasswordPolicy.strength(e.password);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: ListView(
          padding: const EdgeInsets.all(SuSpace.s4),
          children: [
            Row(
              children: [
                if (compact)
                  SuIconButton(
                    key: const Key('detail-back'),
                    icon: LucideIcons.arrowLeft,
                    semanticLabel: 'Back to list',
                    onPressed: widget.onBack,
                  ),
                Expanded(
                  child: Text(
                    e.title,
                    key: const Key('detail-title'),
                    style: SuType.title(c),
                  ),
                ),
                SuIconButton(
                  key: const Key('favorite-toggle'),
                  icon: e.favorite ? LucideIcons.starOff : LucideIcons.star,
                  semanticLabel: e.favorite
                      ? 'Remove favourite'
                      : 'Add favourite',
                  onPressed: () => _save(e.copyWith(favorite: !e.favorite)),
                ),
                SuIconButton(
                  key: const Key('edit-entry'),
                  icon: LucideIcons.pencil,
                  semanticLabel: 'Edit',
                  onPressed: widget.onEdit,
                ),
                SuIconButton(
                  key: const Key('delete-entry'),
                  icon: LucideIcons.trash,
                  semanticLabel: 'Delete',
                  onPressed: _delete,
                ),
              ],
            ),
            const SizedBox(height: SuSpace.s2),
            Wrap(
              children: [
                SuTag(label: _typeLabel(e.type)),
                for (final t in e.tags) SuTag(label: t),
                if (expiry != null)
                  SuTag(
                    label: expiry,
                    status: switch (status) {
                      ExpiryStatus.expired => SuStatus.error,
                      ExpiryStatus.expiringSoon => SuStatus.warning,
                      _ => SuStatus.success,
                    },
                  ),
              ],
            ),
            const SizedBox(height: SuSpace.s4),
            if (e.username.isNotEmpty)
              _Field(
                label: 'Username',
                value: e.username,
                actions: [
                  SuIconButton(
                    key: const Key('copy-username'),
                    icon: LucideIcons.copy,
                    semanticLabel: 'Copy username',
                    onPressed: () =>
                        copySecret(context, e.username, 'Username'),
                  ),
                ],
              ),
            if (e.password.isNotEmpty)
              _Field(
                label: 'Password',
                value: _revealPassword ? e.password : '••••••••••••',
                mono: true,
                footer: _revealPassword
                    ? Text(
                        '${strength.label} · ${strength.bits.round()} bits',
                        style: SuType.caption(c),
                      )
                    : null,
                actions: [
                  SuIconButton(
                    key: const Key('reveal-password'),
                    icon: _revealPassword
                        ? LucideIcons.eyeOff
                        : LucideIcons.eye,
                    semanticLabel: _revealPassword
                        ? 'Hide password'
                        : 'Show password',
                    onPressed: () =>
                        setState(() => _revealPassword = !_revealPassword),
                  ),
                  SuIconButton(
                    key: const Key('copy-password'),
                    icon: LucideIcons.copy,
                    semanticLabel: 'Copy password',
                    onPressed: () =>
                        copySecret(context, e.password, 'Password'),
                  ),
                ],
              ),
            if (e.url.isNotEmpty)
              _Field(
                label: 'Website',
                value: e.url,
                actions: [
                  SuIconButton(
                    icon: LucideIcons.copy,
                    semanticLabel: 'Copy website',
                    onPressed: () => copySecret(context, e.url, 'Website'),
                  ),
                ],
              ),
            if (e.totpUri != null) ...[
              const _Label('One-time code'),
              OtpCodeView(
                uri: e.totpUri!,
                onCopy: (code) => copySecret(context, code, 'Code'),
                onHotpAdvance: (uri) => _save(e.copyWith(totpUri: uri)),
                now: context.read<AppServices>().clock,
              ),
              const SizedBox(height: SuSpace.s4),
            ],
            if (e.notes.isNotEmpty) _Field(label: 'Notes', value: e.notes),
            if (e.recoveryCodes.codes.isNotEmpty) _recovery(c),
            const SizedBox(height: SuSpace.s3),
            SuButton(
              key: const Key('rotate-entry'),
              label: 'Rotate password',
              icon: LucideIcons.refreshCw,
              kind: SuButtonKind.tertiary,
              onPressed: _rotate,
            ),
            if (e.rotationDays != null)
              Padding(
                padding: const EdgeInsets.only(top: SuSpace.s2),
                child: Text(
                  'Rotates every ${e.rotationDays} days.',
                  style: SuType.caption(c),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _recovery(SuColors c) {
    final rc = e.recoveryCodes;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _Label('Recovery codes · ${rc.remaining} of ${rc.codes.length} left'),
        if (rc.isLow) ...[
          SuNotification(
            key: const Key('recovery-low'),
            status: rc.remaining == 0 ? SuStatus.error : SuStatus.warning,
            title: rc.remaining == 0
                ? 'No recovery codes left'
                : 'Only ${rc.remaining} recovery ${rc.remaining == 1 ? 'code' : 'codes'} left',
            message:
                'Generate a new set on the service before you lose access.',
          ),
          const SizedBox(height: SuSpace.s2),
        ],
        Wrap(
          children: [
            SuButton(
              key: const Key('recovery-reveal'),
              label: _revealCodes ? 'Hide codes' : 'Show codes',
              kind: SuButtonKind.tertiary,
              onPressed: () => setState(() => _revealCodes = !_revealCodes),
            ),
            SuButton(
              key: const Key('recovery-copy'),
              label: 'Copy remaining',
              kind: SuButtonKind.ghost,
              onPressed: rc.remaining == 0
                  ? null
                  : () => copySecret(
                      context,
                      rc.exportRemaining(),
                      'Recovery codes',
                    ),
            ),
            SuButton(
              key: const Key('recovery-export'),
              label: 'Save as file',
              kind: SuButtonKind.ghost,
              onPressed: rc.remaining == 0
                  ? null
                  : () => context.read<AppServices>().files.save(
                      'recovery-codes-${e.title.replaceAll(RegExp(r'[^A-Za-z0-9]+'), '-').toLowerCase()}.txt',
                      Uint8List.fromList(
                        utf8.encode(
                          '${e.title} recovery codes\n'
                          'Saved ${context.read<AppServices>().clock().toIso8601String().substring(0, 10)}. Each code works once. Print this, then delete the file.\n\n'
                          '${rc.exportRemaining()}\n',
                        ),
                      ),
                    ),
            ),
          ],
        ),
        if (_revealCodes)
          for (final code in rc.codes)
            SuCheckbox(
              key: Key('recovery-used-${code.value}'),
              label: code.value,
              value: code.used,
              onChanged: code.used
                  ? null
                  : (_) => _save(
                      e.copyWith(recoveryCodes: rc.markUsed(code.value)),
                    ),
            ),
        const SizedBox(height: SuSpace.s3),
        if (_revealCodes)
          Text('Tick a code once you have used it.', style: SuType.caption(c)),
      ],
    );
  }

  static String _typeLabel(EntryType t) => switch (t) {
    EntryType.login => 'Login',
    EntryType.apiKey => 'API key',
    EntryType.encryptionKey => 'Encryption key',
    EntryType.note => 'Note',
    EntryType.totpOnly => 'Authenticator',
  };
}

class _Label extends StatelessWidget {
  const _Label(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(bottom: SuSpace.s1),
    child: Text(text, style: SuType.caption(SuTheme.of(context))),
  );
}

class _Field extends StatelessWidget {
  const _Field({
    required this.label,
    required this.value,
    this.actions = const [],
    this.mono = false,
    this.footer,
  });

  final String label;
  final String value;
  final List<Widget> actions;
  final bool mono;
  final Widget? footer;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: SuSpace.s4),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _Label(label),
          Row(
            children: [
              Expanded(
                child: Text(
                  value,
                  style: mono ? SuType.secret(c) : SuType.body(c),
                ),
              ),
              ...actions,
            ],
          ),
          ?footer,
        ],
      ),
    );
  }
}
