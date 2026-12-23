import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../../core/otp/otp_input.dart';
import '../../../core/password/password_generator.dart';
import '../../../core/recovery/recovery_codes.dart';
import '../bloc/vault_bloc.dart';
import '../domain/vault_entry.dart';

/// Create or edit an entry. [initial] null means a new entry.
class EntryEditor extends StatefulWidget {
  const EntryEditor({
    super.key,
    required this.initial,
    required this.existingTags,
    required this.onDone,
  });

  final VaultEntry? initial;
  final List<String> existingTags;

  /// Called with the saved entry, or null if cancelled.
  final ValueChanged<VaultEntry?> onDone;

  @override
  State<EntryEditor> createState() => _EntryEditorState();
}

const _rotationChoices = <int, String>{
  0: 'No expiry',
  30: 'Every 30 days',
  60: 'Every 60 days',
  90: 'Every 90 days',
  180: 'Every 6 months',
  365: 'Every year',
};

class _EntryEditorState extends State<EntryEditor> {
  late final VaultEntry? _e = widget.initial;
  late final _title = TextEditingController(text: _e?.title ?? '');
  late final _user = TextEditingController(text: _e?.username ?? '');
  late final _pass = TextEditingController(text: _e?.password ?? '');
  late final _url = TextEditingController(text: _e?.url ?? '');
  late final _notes = TextEditingController(text: _e?.notes ?? '');
  late final _tags = TextEditingController(
    text: (_e?.tags ?? const []).join(', '),
  );
  late final _totp = TextEditingController(text: _e?.totpUri ?? '');
  late final _codes = TextEditingController(
    text: (_e?.recoveryCodes.codes ?? const []).map((c) => c.value).join('\n'),
  );
  late EntryType _type = _e?.type ?? EntryType.login;
  late int _rotation = _e?.rotationDays ?? 0;
  String? _titleError;
  String? _totpError;

  @override
  void dispose() {
    for (final c in [
      _title,
      _user,
      _pass,
      _url,
      _notes,
      _tags,
      _totp,
      _codes,
    ]) {
      c.dispose();
    }
    super.dispose();
  }

  bool get _isNote => _type == EntryType.note;
  bool get _isSecretOnly =>
      _type == EntryType.apiKey || _type == EntryType.encryptionKey;

  void _save() {
    final services = context.read<AppServices>();
    final now = services.clock();
    final title = _title.text.trim();
    String? totpUri;
    String? totpError;
    final totpText = _totp.text.trim();
    if (totpText.isNotEmpty && !_isNote) {
      try {
        final r = OtpInput.parse(
          totpText,
          issuer: title,
          account: _user.text.trim(),
        );
        if (r.accounts.length != 1) {
          totpError =
              'This link has ${r.accounts.length} accounts. Import it from the Authenticator tab instead.';
        } else {
          totpUri = r.accounts.single.uri;
        }
      } on FormatException catch (e) {
        totpError = e.message;
      }
    }
    setState(() {
      _titleError = title.isEmpty ? 'Enter a title' : null;
      _totpError = totpError;
    });
    if (_titleError != null || totpError != null) return;

    // Keep the "used" state of codes that are still present.
    final used = {
      for (final c in _e?.recoveryCodes.codes ?? const <RecoveryCode>[])
        if (c.used) c.value,
    };
    final parsed = RecoveryCodes.parse(_codes.text);
    final codes = RecoveryCodes(
      codes: [
        for (final c in parsed.codes) c.copyWith(used: used.contains(c.value)),
      ],
    );

    DateTime? expires;
    int? rotationDays;
    if (_rotation > 0) {
      rotationDays = _rotation;
      expires = (_e?.rotationDays == _rotation && _e?.expiresAt != null)
          ? _e!.expiresAt
          : now.add(Duration(days: _rotation));
    }
    final tags = {
      for (final t in _tags.text.split(','))
        if (t.trim().isNotEmpty) t.trim(),
    }.toList();

    final base =
        _e ?? VaultEntry(id: services.newId(), title: title, updatedAt: now);
    final saved = base.copyWith(
      title: title,
      type: _type,
      username: _isNote ? '' : _user.text.trim(),
      password: _isNote ? '' : _pass.text,
      url: _isNote ? '' : _url.text.trim(),
      notes: _notes.text,
      tags: tags,
      totpUri: totpUri,
      recoveryCodes: _isNote ? const RecoveryCodes() : codes,
      rotationDays: rotationDays,
      expiresAt: expires,
      updatedAt: now,
    );
    context.read<VaultBloc>().add(VaultEvent.saved(saved));
    widget.onDone(saved);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Align(
      alignment: Alignment.topCenter,
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 720),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(SuSpace.s4),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                _e == null ? 'New entry' : 'Edit entry',
                style: SuType.title(c),
              ),
              const SizedBox(height: SuSpace.s4),
              SuDropdown<EntryType>(
                key: const Key('editor-type'),
                label: 'Type',
                options: const {
                  EntryType.login: 'Login',
                  EntryType.apiKey: 'API key',
                  EntryType.encryptionKey: 'Encryption key',
                  EntryType.totpOnly: 'Authenticator only',
                  EntryType.note: 'Secure note',
                },
                value: _type,
                onChanged: (v) => setState(() => _type = v),
              ),
              const SizedBox(height: SuSpace.s4),
              SuTextField(
                key: const Key('editor-title'),
                controller: _title,
                label: 'Title',
                errorText: _titleError,
                onChanged: (_) {
                  if (_titleError != null) setState(() => _titleError = null);
                },
              ),
              if (!_isNote) ...[
                if (!_isSecretOnly) ...[
                  const SizedBox(height: SuSpace.s4),
                  SuTextField(
                    key: const Key('editor-username'),
                    controller: _user,
                    label: 'Username or email',
                  ),
                ],
                const SizedBox(height: SuSpace.s4),
                SuTextField(
                  key: const Key('editor-password'),
                  controller: _pass,
                  label: _isSecretOnly ? 'Secret' : 'Password',
                  obscure: true,
                ),
                const SizedBox(height: SuSpace.s2),
                Align(
                  alignment: Alignment.centerLeft,
                  child: SuButton(
                    key: const Key('editor-generate'),
                    label: 'Generate',
                    icon: LucideIcons.dices,
                    kind: SuButtonKind.tertiary,
                    onPressed: () => setState(
                      () => _pass.text = PasswordGenerator().generate(
                        const PasswordOptions(),
                      ),
                    ),
                  ),
                ),
                if (!_isSecretOnly) ...[
                  const SizedBox(height: SuSpace.s4),
                  SuTextField(
                    key: const Key('editor-url'),
                    controller: _url,
                    label: 'Website',
                    keyboardType: TextInputType.url,
                  ),
                ],
                const SizedBox(height: SuSpace.s4),
                SuTextField(
                  key: const Key('editor-totp'),
                  controller: _totp,
                  label: 'Authenticator secret or otpauth:// link',
                  helper: 'Optional. Gives you live one-time codes.',
                  errorText: _totpError,
                  obscure: true,
                ),
              ],
              const SizedBox(height: SuSpace.s4),
              SuTextField(
                key: const Key('editor-notes'),
                controller: _notes,
                label: 'Notes',
                minLines: 3,
                maxLines: 8,
              ),
              const SizedBox(height: SuSpace.s4),
              SuTextField(
                key: const Key('editor-tags'),
                controller: _tags,
                label: 'Tags',
                helper: widget.existingTags.isEmpty
                    ? 'Separate with commas'
                    : 'Separate with commas. In use: ${widget.existingTags.join(', ')}',
              ),
              if (!_isNote) ...[
                const SizedBox(height: SuSpace.s4),
                SuDropdown<int>(
                  key: const Key('editor-expiry'),
                  label: 'Rotation reminder',
                  options: _rotationChoices,
                  value: _rotation,
                  onChanged: (v) => setState(() => _rotation = v),
                ),
                const SizedBox(height: SuSpace.s4),
                SuTextField(
                  key: const Key('editor-recovery'),
                  controller: _codes,
                  label: 'Recovery codes',
                  helper: 'One per line, or separated by spaces or commas.',
                  minLines: 2,
                  maxLines: 8,
                ),
              ],
              const SizedBox(height: SuSpace.s5),
              Wrap(
                children: [
                  SuButton(
                    key: const Key('editor-save'),
                    label: 'Save',
                    onPressed: _save,
                  ),
                  SuButton(
                    key: const Key('editor-cancel'),
                    label: 'Cancel',
                    kind: SuButtonKind.secondary,
                    onPressed: () => widget.onDone(null),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
