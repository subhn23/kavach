import 'dart:convert';
import 'dart:typed_data';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../browser/view/browser_settings.dart';
import '../../icons/site_avatar.dart';
import '../../../app/services.dart';
import '../../../core/crypto/errors.dart';
import '../../session/domain/master_password_policy.dart';
import '../../autofill/view/autofill_settings.dart';
import '../../backup/view/backup_section.dart';
import '../../transfer/browser_import.dart';
import '../../transfer/chromium_import.dart';
import '../../transfer/csv.dart';
import '../../transfer/exporter.dart';
import '../../transfer/importer.dart';
import 'browser_import_dialog.dart';
import '../../transfer/recovery_kit.dart';
import '../../vault/bloc/vault_bloc.dart';
import '../../vault/data/vault_repository.dart';
import '../../vault/domain/vault_entry.dart';
import '../app_settings.dart';
import '../settings_cubit.dart';

class SettingsPage extends StatefulWidget {
  const SettingsPage({super.key, this.version = '1.0.0'});
  final String version;

  @override
  State<SettingsPage> createState() => _SettingsPageState();
}

class _SettingsPageState extends State<SettingsPage> {
  void _refreshIcons() {
    final icons = context
        .getInheritedWidgetOfExactType<SiteIconsScope>()
        ?.notifier;
    if (icons == null) return;
    icons.refresh(context.read<VaultBloc>().state.entries);
    showSuToast(context, 'Refreshing website icons');
  }

  bool _bioAvailable = false;
  bool _bioEnabled = false;

  @override
  void initState() {
    super.initState();
    _loadBio();
  }

  Future<void> _loadBio() async {
    final b = context.read<AppServices>().biometrics;
    final a = await b.isAvailable;
    final e = await b.isEnabled;
    if (mounted) {
      setState(() {
        _bioAvailable = a;
        _bioEnabled = e;
      });
    }
  }

  AppServices get _services => context.read<AppServices>();
  SettingsCubit get _cubit => context.read<SettingsCubit>();

  void _toast(String text, {SuStatus status = SuStatus.success}) {
    if (!mounted) return;
    showSuToast(
      context,
      text,
      status: status,
      duration: const Duration(seconds: 2),
    );
  }

  // ── security ──

  Future<void> _toggleBiometric() async {
    final b = _services.biometrics;
    if (_bioEnabled) {
      await b.disable();
      if (mounted) setState(() => _bioEnabled = false);
      return;
    }
    final repo = _services.repository;
    final pw = await showSuDialog<String>(
      context,
      builder: (_) => _AskPassword<String>(
        title: 'Turn on device unlock',
        explain: 'Your master password will be kept in the secure storage of this device and released after a fingerprint, face or screen lock check. Anyone who knows your screen lock can then open the vault.',
        fieldKey: 'bio-password',
        confirmKey: 'bio-confirm',
        verify: (p) async => await repo.verifyPassword(p) ? p : null,
      ),
    );
    if (pw == null) return;
    final ok = await b.enable(pw);
    if (mounted) setState(() => _bioEnabled = ok);
    _toast(
      ok ? 'Device unlock is on' : 'Could not turn on device unlock',
      status: ok ? SuStatus.success : SuStatus.error,
    );
  }

  Future<void> _changePassword() async {
    final changed = await showSuDialog<bool>(
      context,
      builder: (_) => _ChangePasswordDialog(repository: _services.repository),
    );
    if (changed == true) {
      // A stored biometric password is now stale.
      await _services.biometrics.disable();
      if (mounted) setState(() => _bioEnabled = false);
      _toast('Master password changed');
    }
  }

  // ── data ──

  Future<void> _exportPlain(
    String name,
    String Function(List<VaultEntry>) build,
  ) async {
    final entries = _services.repository.entries;
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Export without encryption?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('export-confirm'),
            label: 'Export',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: const Text(Exporter.plainWarning),
      ),
    );
    if (ok != true) return;
    await _services.files.save(
      name,
      Uint8List.fromList(utf8.encode(build(entries))),
    );
    _toast('Exported ${entries.length} entries');
  }

  Future<void> _exportEncrypted() async {
    final entries = _services.repository.entries;
    final crypto = _services.crypto;
    final bytes = await showSuDialog<Uint8List>(
      context,
      builder: (_) => _ExportPasswordDialog(
        build: (pw) => Exporter.encrypted(entries, pw, crypto),
      ),
    );
    if (bytes == null) return;
    await _services.files.save('kavach-export.kvch', bytes);
    _toast('Encrypted export saved');
  }

  Future<void> _recoveryKit() async {
    final text = RecoveryKit.text(
      now: _services.clock(),
      kdf: _services.crypto.targetParams,
      vaultPath: _services.vaultLocation,
      entryCount: _services.repository.entries.length,
    );
    await _services.files.save(
      'kavach-recovery-kit.txt',
      Uint8List.fromList(utf8.encode(text)),
    );
    _toast('Recovery kit saved. Print it and store it safely.');
  }

  static String _csvSourceLabel(String text) {
    try {
      final rows = Csv.parse(text);
      if (rows.isNotEmpty) {
        final label = BrowserGuide.sourceLabel(rows.first);
        if (label != null) return label;
      }
    } catch (_) {}
    return 'a CSV file';
  }

  Future<void> _importFromBrowser() async {
    final choice = await showSuDialog<BrowserImportChoice>(
      context,
      builder: (_) => const BrowserImportDialog(),
    );
    if (choice == null || !mounted) return;
    switch (choice) {
      case ImportFromFile():
        await _import();
      case ImportDirectly(:final browserId):
        await _importDirectly(browserId);
    }
  }

  Future<void> _importDirectly(String browserId) async {
    final label = BrowserGuide.byId(browserId)?.label ?? 'your browser';
    BrowserReadResult result;
    try {
      result = await _services.browsers.read(browserId);
    } on BrowserImportException catch (e) {
      await _showImportError(e.message);
      return;
    } catch (_) {
      await _showImportError('Kavach could not read $label.');
      return;
    }
    if (!mounted) return;
    if (result.logins.isEmpty) {
      await _showImportError(
        result.failed > 0
            ? 'Found logins in $label but could not decrypt them. Export a file '
                  'from $label instead.'
            : 'No logins were found in $label.',
      );
      return;
    }
    final entries = Importer.fromBrowserLogins(
      result.logins,
      now: _services.clock(),
      newId: _services.newId,
    );
    await _confirmAndAdd(entries, label, result.failed);
  }

  Future<void> _confirmAndAdd(
    List<VaultEntry> entries,
    String sourceLabel,
    int skipped,
  ) async {
    final vault = context.read<VaultBloc>();
    final n = entries.length;
    final go = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Import $n ${n == 1 ? 'entry' : 'entries'}?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('import-confirm'),
            label: 'Import',
            onPressed: n == 0 ? null : () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: Text(
          'Found $n ${n == 1 ? 'entry' : 'entries'} in $sourceLabel'
          '${skipped > 0 ? ' ($skipped skipped)' : ''}. They are added to your vault; nothing is overwritten except entries that share an id with an export from Kavach. Delete the original file afterwards.',
        ),
      ),
    );
    if (go == true) {
      vault.add(VaultEvent.savedMany(entries));
      _toast('Imported $n ${n == 1 ? 'entry' : 'entries'}');
    }
  }

  Future<void> _import() async {
    final picked = await _services.files.pick();
    if (picked == null || !mounted) return;
    final bytes = picked.bytes;
    List<VaultEntry>? entries;
    String sourceLabel = 'the file';
    var skipped = 0;
    try {
      if (bytes.length > 4 &&
          utf8.decode(bytes.sublist(0, 4), allowMalformed: true) == 'KVCH') {
        final crypto = _services.crypto;
        entries = await showSuDialog<List<VaultEntry>>(
          context,
          builder: (_) => _AskPassword<List<VaultEntry>>(
            title: 'Encrypted export',
            explain:
                'Enter the password you chose when you exported this file.',
            fieldKey: 'import-password',
            confirmKey: 'import-unlock',
            confirmLabel: 'Unlock file',
            verify: (p) async {
              try {
                return await Importer.decryptExport(bytes, p, crypto);
              } on WrongPasswordOrCorruptVault {
                return null;
              }
            },
          ),
        );
        sourceLabel = 'a Kavach export';
      } else {
        final text = utf8.decode(bytes);
        final r = Importer.parse(
          text,
          now: _services.clock(),
          newId: _services.newId,
        );
        entries = r.entries;
        skipped = r.skipped;
        sourceLabel = switch (r.format) {
          ImportFormat.bitwardenCsv => 'Bitwarden CSV',
          ImportFormat.bitwardenJson => 'Bitwarden JSON',
          ImportFormat.kavachCsv => 'a Kavach CSV',
          ImportFormat.genericCsv => _csvSourceLabel(text),
        };
      }
    } on ImportException catch (e) {
      await _showImportError(e.message);
      return;
    } on FormatException {
      await _showImportError('This file could not be read as text.');
      return;
    }
    if (entries == null || !mounted) return;
    await _confirmAndAdd(entries, sourceLabel, skipped);
  }

  Future<void> _showImportError(String message) => showSuDialog<void>(
    context,
    builder: (ctx) => SuDialog(
      title: 'Could not import',
      actions: [
        SuButton(label: 'OK', onPressed: () => Navigator.of(ctx).pop()),
      ],
      child: Text(message, key: const Key('import-error')),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocBuilder<SettingsCubit, AppSettings>(
      builder: (context, s) {
        void set(AppSettings Function(AppSettings) f) => _cubit.update(f);
        final choice = s.accentId == 'custom'
            ? SuAccentChoice.custom(s.accentSeed)
            : SuAccentChoice(id: s.accentId, seed: s.accentSeed);
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(SuSpace.s4),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Settings', style: SuType.title(c)),
                  _Section('Appearance', [
                    SuSegmented<ThemePreference>(
                      options: const {
                        ThemePreference.system: 'System',
                        ThemePreference.light: 'Light',
                        ThemePreference.dark: 'Dark',
                      },
                      value: s.themeMode,
                      itemKey: (v) => Key('set-theme-${v.name}'),
                      onChanged: (v) => set((x) => x.copyWith(themeMode: v)),
                    ),
                    const SizedBox(height: SuSpace.s4),
                    Text('Accent colour', style: SuType.caption(c)),
                    const SizedBox(height: SuSpace.s2),
                    SuAccentPicker(
                      selected: choice,
                      onChanged: (a) => set(
                        (x) => x.copyWith(
                          accentId: a.id,
                          customAccentHex: a.isCustom
                              ? SuAccentColor.toHex(a.seed)
                              : null,
                        ),
                      ),
                    ),
                    const SizedBox(height: SuSpace.s3),
                    SuSwitchTile(
                      key: const Key('set-site-icons'),
                      label: 'Show website icons',
                      value: s.showSiteIcons,
                      onChanged: (v) =>
                          set((x) => x.copyWith(showSiteIcons: v)),
                    ),
                    Text(
                      'Each icon is fetched from its own website, which sees a request from your network. No icon service is used.',
                      style: SuType.caption(c),
                    ),
                    if (s.showSiteIcons) ...[
                      const SizedBox(height: SuSpace.s3),
                      Align(
                        alignment: Alignment.centerLeft,
                        child: SuButton(
                          key: const Key('refresh-site-icons'),
                          label: 'Refresh icons',
                          icon: LucideIcons.refreshCw,
                          kind: SuButtonKind.tertiary,
                          onPressed: _refreshIcons,
                        ),
                      ),
                    ],
                  ]),
                  _Section('Security', [
                    SuDropdown<int>(
                      key: const Key('set-autolock'),
                      label: 'Lock after inactivity',
                      options: const {
                        0: 'Never',
                        1: '1 minute',
                        5: '5 minutes',
                        15: '15 minutes',
                        30: '30 minutes',
                      },
                      value: s.autoLockMinutes,
                      onChanged: (v) =>
                          set((x) => x.copyWith(autoLockMinutes: v)),
                    ),
                    const SizedBox(height: SuSpace.s3),
                    SuSwitchTile(
                      key: const Key('set-lock-background'),
                      label: 'Lock when the app goes to the background',
                      value: s.lockOnBackground,
                      onChanged: (v) =>
                          set((x) => x.copyWith(lockOnBackground: v)),
                    ),
                    const SizedBox(height: SuSpace.s3),
                    SuDropdown<int>(
                      key: const Key('set-clipboard'),
                      label: 'Clear copied secrets after',
                      options: const {
                        0: 'Never',
                        15: '15 seconds',
                        30: '30 seconds',
                        60: '60 seconds',
                      },
                      value: s.clipboardClearSeconds,
                      onChanged: (v) =>
                          set((x) => x.copyWith(clipboardClearSeconds: v)),
                    ),
                    if (_bioAvailable) ...[
                      const SizedBox(height: SuSpace.s3),
                      SuSwitchTile(
                        key: const Key('set-biometric'),
                        label: 'Unlock with fingerprint or screen lock',
                        value: _bioEnabled,
                        onChanged: (_) => _toggleBiometric(),
                      ),
                    ],
                    const SizedBox(height: SuSpace.s4),
                    Align(
                      alignment: Alignment.centerLeft,
                      child: SuButton(
                        key: const Key('change-password'),
                        label: 'Change master password',
                        kind: SuButtonKind.tertiary,
                        onPressed: _changePassword,
                      ),
                    ),
                  ]),
                  _Section('Expiry reminders', [
                    Wrap(
                      spacing: SuSpace.s4,
                      children: [
                        for (final d in const [14, 7, 1])
                          SuCheckbox(
                            key: Key('set-day-$d'),
                            label: '$d ${d == 1 ? 'day' : 'days'} before',
                            value: s.reminderDays.contains(d),
                            onChanged: (on) => set(
                              (x) => x.copyWith(
                                reminderDays: [
                                  for (final k in const [14, 7, 1])
                                    if (k == d
                                        ? on
                                        : x.reminderDays.contains(k))
                                      k,
                                ],
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: SuSpace.s2),
                    SuSwitchTile(
                      key: const Key('set-hide-names'),
                      label: 'Hide entry names in notifications',
                      value: s.hideNotificationNames,
                      onChanged: (v) =>
                          set((x) => x.copyWith(hideNotificationNames: v)),
                    ),
                  ]),
                  if (_services.autofill.isSupported)
                    const _Section('Autofill', [AutofillSettings()]),
                  if (_services.browser != null)
                    const _Section('Browsers', [BrowserSettings()]),
                  _Section('Your data', [
                    Wrap(
                      children: [
                        SuButton(
                          key: const Key('import'),
                          label: 'Import',
                          icon: LucideIcons.upload,
                          kind: SuButtonKind.tertiary,
                          onPressed: _import,
                        ),
                        SuButton(
                          key: const Key('import-browser'),
                          label: 'From browser',
                          icon: LucideIcons.globe,
                          kind: SuButtonKind.tertiary,
                          onPressed: _importFromBrowser,
                        ),
                        SuButton(
                          key: const Key('export-csv'),
                          label: 'Export CSV',
                          icon: LucideIcons.download,
                          kind: SuButtonKind.tertiary,
                          onPressed: () =>
                              _exportPlain('kavach-export.csv', Exporter.csv),
                        ),
                        SuButton(
                          key: const Key('export-json'),
                          label: 'Export JSON',
                          icon: LucideIcons.download,
                          kind: SuButtonKind.tertiary,
                          onPressed: () =>
                              _exportPlain('kavach-export.json', Exporter.json),
                        ),
                        SuButton(
                          key: const Key('export-encrypted'),
                          label: 'Encrypted export',
                          icon: LucideIcons.lock,
                          kind: SuButtonKind.tertiary,
                          onPressed: _exportEncrypted,
                        ),
                        SuButton(
                          key: const Key('recovery-kit'),
                          label: 'Recovery kit',
                          icon: LucideIcons.fileText,
                          kind: SuButtonKind.tertiary,
                          onPressed: _recoveryKit,
                        ),
                      ],
                    ),
                  ]),
                  const _Section('Backups', [BackupSection()]),
                  _Section('About', [
                    Text('Kavach ${widget.version}', style: SuType.body(c)),
                    const SizedBox(height: SuSpace.s1),
                    Text(
                      'Open source (MIT). No accounts, no analytics, no tracking. Your vault never leaves this device unless you export or back it up.',
                      style: SuType.subtle(c),
                    ),
                  ]),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.title, this.children);
  final String title;
  final List<Widget> children;

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return Padding(
      padding: const EdgeInsets.only(top: SuSpace.s5),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(title, style: SuType.heading(c)),
          const SizedBox(height: SuSpace.s3),
          SuCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }
}

/// Asks for a password and runs [verify]. A null result means "wrong password".
class _AskPassword<T> extends StatefulWidget {
  const _AskPassword({
    required this.title,
    required this.explain,
    required this.fieldKey,
    required this.confirmKey,
    required this.verify,
    this.confirmLabel = 'Turn on',
  });

  final String title;
  final String explain;
  final String fieldKey;
  final String confirmKey;
  final String confirmLabel;
  final Future<T?> Function(String) verify;

  @override
  State<_AskPassword<T>> createState() => _AskPasswordState<T>();
}

class _AskPasswordState<T> extends State<_AskPassword<T>> {
  final _ctrl = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    final r = await widget.verify(_ctrl.text);
    if (!mounted) return;
    if (r == null) {
      setState(() {
        _busy = false;
        _error = 'Wrong password';
      });
    } else {
      Navigator.of(context).pop(r);
    }
  }

  @override
  Widget build(BuildContext context) => SuDialog(
    title: widget.title,
    actions: [
      SuButton(
        label: 'Cancel',
        kind: SuButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
      SuButton(
        key: Key(widget.confirmKey),
        label: widget.confirmLabel,
        onPressed: _busy ? null : _go,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(widget.explain),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: Key(widget.fieldKey),
          controller: _ctrl,
          label: 'Password',
          obscure: true,
          autofocus: true,
          errorText: _error,
          onSubmitted: (_) => _busy ? null : _go(),
        ),
      ],
    ),
  );
}

class _ExportPasswordDialog extends StatefulWidget {
  const _ExportPasswordDialog({required this.build});
  final Future<Uint8List> Function(String) build;

  @override
  State<_ExportPasswordDialog> createState() => _ExportPasswordDialogState();
}

class _ExportPasswordDialogState extends State<_ExportPasswordDialog> {
  final _pw = TextEditingController();
  final _confirm = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pw.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final issue = MasterPasswordPolicy.check(_pw.text, _confirm.text);
    if (issue != null) {
      setState(
        () => _error = switch (issue) {
          MasterPasswordIssue.tooShort =>
            'Use at least ${MasterPasswordPolicy.minLength} characters',
          MasterPasswordIssue.mismatch => 'Passwords do not match',
          MasterPasswordIssue.tooWeak => 'Too easy to guess',
        },
      );
      return;
    }
    setState(() {
      _busy = true;
      _error = null;
    });
    final bytes = await widget.build(_pw.text);
    if (mounted) Navigator.of(context).pop(bytes);
  }

  @override
  Widget build(BuildContext context) => SuDialog(
    title: 'Encrypted export',
    actions: [
      SuButton(
        label: 'Cancel',
        kind: SuButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(),
      ),
      SuButton(
        key: const Key('ex-save'),
        label: 'Save file',
        onPressed: _busy ? null : _save,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Choose a password for this file. You need it to import the file later. It can differ from your master password.',
        ),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: const Key('ex-password'),
          controller: _pw,
          label: 'File password',
          obscure: true,
        ),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: const Key('ex-confirm'),
          controller: _confirm,
          label: 'Confirm password',
          obscure: true,
          errorText: _error,
        ),
      ],
    ),
  );
}

class _ChangePasswordDialog extends StatefulWidget {
  const _ChangePasswordDialog({required this.repository});
  final VaultRepository repository;

  @override
  State<_ChangePasswordDialog> createState() => _ChangePasswordDialogState();
}

class _ChangePasswordDialogState extends State<_ChangePasswordDialog> {
  final _cur = TextEditingController();
  final _new = TextEditingController();
  final _confirm = TextEditingController();
  String? _curError;
  String? _newError;
  bool _busy = false;

  @override
  void dispose() {
    _cur.dispose();
    _new.dispose();
    _confirm.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final issue = MasterPasswordPolicy.check(_new.text, _confirm.text);
    setState(() {
      _curError = null;
      _newError = switch (issue) {
        null => null,
        MasterPasswordIssue.tooShort =>
          'Use at least ${MasterPasswordPolicy.minLength} characters',
        MasterPasswordIssue.mismatch => 'Passwords do not match',
        MasterPasswordIssue.tooWeak =>
          'Too easy to guess. Try a longer phrase.',
      };
    });
    if (issue != null) return;
    setState(() => _busy = true);
    try {
      await widget.repository.changeMasterPassword(
        current: _cur.text,
        next: _new.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } on WrongPasswordOrCorruptVault {
      if (mounted) {
        setState(() {
          _busy = false;
          _curError = 'Current password is wrong';
        });
      }
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _newError = 'Could not save. Your old password still works.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SuDialog(
    title: 'Change master password',
    actions: [
      SuButton(
        label: 'Cancel',
        kind: SuButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      SuButton(
        key: const Key('cp-save'),
        label: 'Change',
        onPressed: _busy ? null : _save,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SuTextField(
          key: const Key('cp-current'),
          controller: _cur,
          label: 'Current password',
          obscure: true,
          errorText: _curError,
        ),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: const Key('cp-new'),
          controller: _new,
          label: 'New password',
          obscure: true,
        ),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: const Key('cp-confirm'),
          controller: _confirm,
          label: 'Confirm new password',
          obscure: true,
          errorText: _newError,
        ),
      ],
    ),
  );
}
