import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../../core/otp/otp_input.dart';
import '../../transfer/exporter.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../../vault/domain/vault_entry.dart';
import '../../vault/view/copy_helper.dart';
import '../../vault/view/totp_code_view.dart';

class AuthenticatorPage extends StatelessWidget {
  const AuthenticatorPage({super.key});

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocBuilder<VaultBloc, VaultState>(
      builder: (context, s) {
        final items = s.entries.where((e) => e.totpUri != null).toList()
          ..sort(
            (a, b) => a.title.toLowerCase().compareTo(b.title.toLowerCase()),
          );
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(SuSpace.s4),
              children: [
                Row(
                  children: [
                    Expanded(
                      child: Text('Authenticator', style: SuType.title(c)),
                    ),
                    SuButton(
                      key: const Key('auth-add'),
                      label: 'Add',
                      icon: LucideIcons.plus,
                      onPressed: () => _add(context),
                    ),
                  ],
                ),
                const SizedBox(height: SuSpace.s1),
                Text(
                  'Codes refresh every 30 seconds. Tap a code to copy it.',
                  style: SuType.subtle(c),
                ),
                const SizedBox(height: SuSpace.s4),
                if (items.isEmpty)
                  Padding(
                    key: const Key('auth-empty'),
                    padding: const EdgeInsets.symmetric(vertical: SuSpace.s6),
                    child: Column(
                      children: [
                        Icon(LucideIcons.timer, size: 40, color: c.textSubtle),
                        const SizedBox(height: SuSpace.s3),
                        Text(
                          'No authenticator accounts yet',
                          style: SuType.heading(c),
                        ),
                        const SizedBox(height: SuSpace.s2),
                        Text(
                          'Paste a secret key or a link from the service you want to protect, or import a Google Authenticator export.',
                          textAlign: TextAlign.center,
                          style: SuType.subtle(c),
                        ),
                      ],
                    ),
                  )
                else ...[
                  for (final e in items) _Row(entry: e),
                  const SizedBox(height: SuSpace.s3),
                  SuButton(
                    key: const Key('auth-export'),
                    label: 'Export links',
                    kind: SuButtonKind.tertiary,
                    icon: LucideIcons.download,
                    onPressed: () => _export(context, items),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
  }

  Future<void> _export(BuildContext context, List<VaultEntry> items) async {
    final services = context.read<AppServices>();
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Export authenticator links',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('auth-export-confirm'),
            label: 'Export',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: const Text(Exporter.plainWarning),
      ),
    );
    if (ok != true) return;
    final text = items.map((e) => e.totpUri).join('\n');
    await services.files.save(
      'kavach-authenticator.txt',
      Uint8List.fromList(utf8.encode('$text\n')),
    );
    if (context.mounted) {
      showSuToast(
        context,
        'Exported ${items.length} accounts',
        status: SuStatus.success,
        duration: const Duration(seconds: 2),
      );
    }
  }

  Future<void> _add(BuildContext context) async {
    final result = await showSuDialog<List<VaultEntry>>(
      context,
      builder: (_) => const _AddDialog(),
    );
    if (result != null && result.isNotEmpty && context.mounted) {
      context.read<VaultBloc>().add(VaultEvent.savedMany(result));
    }
  }
}

class _Row extends StatelessWidget {
  const _Row({required this.entry});
  final VaultEntry entry;

  Future<void> _delete(BuildContext context) async {
    final keepsLogin =
        entry.password.isNotEmpty ||
        entry.username.isNotEmpty && entry.type != EntryType.totpOnly;
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Remove ${entry.title}?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('confirm-delete'),
            label: 'Remove',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          keepsLogin
              ? 'Only the authenticator is removed. The password stays in your vault. Make sure you can still sign in to the service.'
              : 'You will no longer get codes for this account. Make sure you can still sign in to the service.',
        ),
      ),
    );
    if (ok != true || !context.mounted) return;
    final bloc = context.read<VaultBloc>();
    if (keepsLogin) {
      bloc.add(VaultEvent.saved(entry.copyWith(totpUri: null)));
    } else {
      bloc.add(VaultEvent.deleted(entry.id));
    }
  }

  Future<void> _rename(BuildContext context) async {
    final ctrl = TextEditingController(text: entry.title);
    final name = await showSuDialog<String>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Rename',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          SuButton(
            key: const Key('auth-rename-save'),
            label: 'Save',
            onPressed: () => Navigator.of(ctx).pop(ctrl.text.trim()),
          ),
        ],
        child: SuTextField(
          key: const Key('auth-rename-field'),
          controller: ctrl,
          label: 'Name',
          autofocus: true,
        ),
      ),
    );
    ctrl.dispose();
    if (name != null && name.isNotEmpty && context.mounted) {
      context.read<VaultBloc>().add(
        VaultEvent.saved(entry.copyWith(title: name)),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return KeyedSubtree(
      key: Key('auth-${entry.id}'),
      child: Container(
        margin: const EdgeInsets.only(bottom: SuSpace.s3),
        padding: const EdgeInsets.all(SuSpace.s4),
        decoration: BoxDecoration(
          color: c.layer,
          border: Border.all(color: c.border),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(entry.title, style: SuType.heading(c)),
                      if (entry.username.isNotEmpty)
                        Text(entry.username, style: SuType.subtle(c)),
                    ],
                  ),
                ),
                SuIconButton(
                  key: Key('auth-rename-${entry.id}'),
                  icon: LucideIcons.pencil,
                  semanticLabel: 'Rename',
                  onPressed: () => _rename(context),
                ),
                SuIconButton(
                  key: Key('auth-delete-${entry.id}'),
                  icon: LucideIcons.trash,
                  semanticLabel: 'Remove',
                  onPressed: () => _delete(context),
                ),
              ],
            ),
            const SizedBox(height: SuSpace.s3),
            OtpCodeView(
              uri: entry.totpUri!,
              showNext: true,
              now: context.read<AppServices>().clock,
              onCopy: (code) => copySecret(context, code, 'Code'),
              onHotpAdvance: (uri) => context.read<VaultBloc>().add(
                VaultEvent.saved(entry.copyWith(totpUri: uri)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AddDialog extends StatefulWidget {
  const _AddDialog();

  @override
  State<_AddDialog> createState() => _AddDialogState();
}

class _AddDialogState extends State<_AddDialog> {
  final _input = TextEditingController();
  final _issuer = TextEditingController();
  final _account = TextEditingController();
  String? _error;

  Future<void> _scan() async {
    final qr = context.read<AppServices>().qr;
    final text = await qr?.scan(context);
    if (text != null && mounted) {
      setState(() {
        _input.text = text;
        _error = null;
      });
    }
  }

  @override
  void dispose() {
    _input.dispose();
    _issuer.dispose();
    _account.dispose();
    super.dispose();
  }

  void _submit() {
    final services = context.read<AppServices>();
    try {
      final r = OtpInput.parse(
        _input.text,
        issuer: _issuer.text.trim(),
        account: _account.text.trim(),
      );
      final now = services.clock();
      final entries = [
        for (final a in r.accounts)
          VaultEntry(
            id: services.newId(),
            title: a.issuer.isNotEmpty
                ? a.issuer
                : (a.account.isNotEmpty ? a.account : 'Account'),
            username: a.account,
            type: EntryType.totpOnly,
            totpUri: a.uri,
            updatedAt: now,
          ),
      ];
      Navigator.of(context).pop(entries);
    } on FormatException catch (e) {
      setState(() => _error = e.message);
    }
  }

  @override
  Widget build(BuildContext context) {
    return SuDialog(
      title: 'Add authenticator account',
      actions: [
        SuButton(
          label: 'Cancel',
          kind: SuButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
        SuButton(
          key: const Key('auth-submit'),
          label: 'Add',
          onPressed: _submit,
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SuTextField(
            key: const Key('auth-input'),
            controller: _input,
            label: 'Secret key or link',
            helper: 'A secret key, an otpauth:// link, or a Google Authenticator export link.',
            errorText: _error,
            minLines: 2,
            maxLines: 4,
          ),
          if (context.read<AppServices>().qr != null) ...[
            const SizedBox(height: SuSpace.s2),
            Align(
              alignment: Alignment.centerLeft,
              child: SuButton(
                key: const Key('auth-scan'),
                label: 'Scan QR code',
                icon: LucideIcons.scanLine,
                kind: SuButtonKind.tertiary,
                onPressed: _scan,
              ),
            ),
          ],
          const SizedBox(height: SuSpace.s3),
          SuTextField(
            key: const Key('auth-issuer'),
            controller: _issuer,
            label: 'Service (optional)',
          ),
          const SizedBox(height: SuSpace.s3),
          SuTextField(
            key: const Key('auth-account'),
            controller: _account,
            label: 'Account (optional)',
          ),
        ],
      ),
    );
  }
}
