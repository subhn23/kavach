import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../session/bloc/session_bloc.dart';
import '../../settings/app_settings.dart';
import '../../settings/settings_cubit.dart';
import '../backup_service.dart';
import '../backup_target.dart';

/// Backups settings: where, how often, back up now, and restore a version.
class BackupSection extends StatefulWidget {
  const BackupSection({super.key});

  @override
  State<BackupSection> createState() => _BackupSectionState();
}

class _BackupSectionState extends State<BackupSection> {
  List<BackupInfo>? _versions;
  String? _error;
  bool _busy = false;
  String? _loadedFor;

  BackupService? _service(AppSettings s) {
    final folder = s.backupFolder;
    if (folder == null) return null;
    final services = context.read<AppServices>();
    return BackupService(
      services.repository,
      FolderBackupTarget(Directory(folder)),
      clock: services.clock,
    );
  }

  Future<void> _load(AppSettings s) async {
    _loadedFor = s.backupFolder;
    final svc = _service(s);
    if (svc == null) {
      setState(() => _versions = null);
      return;
    }
    try {
      final v = await svc.versions();
      if (!mounted) return;
      setState(() {
        _versions = v;
        _error = null;
      });
    } on BackupException catch (e) {
      if (!mounted) return;
      setState(() {
        _versions = const [];
        _error = e.message;
      });
    }
  }

  void _toast(String m, {bool error = false}) {
    if (!mounted) return;
    showSuToast(
      context,
      m,
      status: error ? SuStatus.error : SuStatus.success,
      duration: const Duration(seconds: 2),
    );
  }

  Future<void> _chooseFolder() async {
    final cubit = context.read<SettingsCubit>();
    final dir = await context.read<AppServices>().files.pickDirectory();
    if (dir == null) return;
    await cubit.update((x) => x.copyWith(backupFolder: dir));
  }

  Future<void> _backupNow(AppSettings s) async {
    final svc = _service(s);
    if (svc == null) return;
    setState(() => _busy = true);
    try {
      await svc.backupNow();
      _toast('Encrypted backup saved');
    } on BackupException catch (e) {
      _toast(e.message, error: true);
    }
    if (mounted) setState(() => _busy = false);
    await _load(s);
  }

  Future<void> _restore(AppSettings s, BackupInfo b) async {
    final svc = _service(s);
    if (svc == null) return;
    SessionBloc? session;
    try {
      session = context.read<SessionBloc>();
    } catch (_) {}
    final done = await showSuDialog<bool>(
      context,
      builder: (_) => _RestoreDialog(service: svc, backup: b),
    );
    if (done == true) {
      session?.add(const SessionEvent.lockRequested(byUser: true));
      _toast('Restored. Unlock with the password that backup was made with.');
    }
  }

  String _date(DateTime t) {
    final l = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return '${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocConsumer<SettingsCubit, AppSettings>(
      listenWhen: (a, b) => a.backupFolder != b.backupFolder,
      listener: (_, s) => _load(s),
      builder: (context, s) {
        if (_loadedFor != s.backupFolder ||
            (_versions == null && s.backupFolder != null && _error == null)) {
          _loadedFor = s.backupFolder;
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted) _load(s);
          });
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Backups are copies of your encrypted vault file. They open only with the master password in use when they were made.',
              style: SuType.subtle(c),
            ),
            const SizedBox(height: SuSpace.s3),
            Row(
              children: [
                Expanded(
                  child: Text(
                    s.backupFolder ?? 'No backup folder chosen',
                    key: const Key('backup-folder'),
                    style: SuType.code(c),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
                SuButton(
                  key: const Key('backup-choose'),
                  label: s.backupFolder == null ? 'Choose folder' : 'Change',
                  kind: SuButtonKind.tertiary,
                  onPressed: _chooseFolder,
                ),
              ],
            ),
            Text(
              'Tip: pick a folder that Google Drive, iCloud Drive or OneDrive syncs to keep copies off this device. Direct Google Drive sign-in is not set up in this build.',
              style: SuType.caption(c),
            ),
            if (s.backupFolder != null) ...[
              const SizedBox(height: SuSpace.s3),
              SuDropdown<int>(
                key: const Key('backup-every'),
                label: 'Back up automatically',
                options: const {
                  0: 'Only when I ask',
                  1: 'Daily',
                  7: 'Weekly',
                  30: 'Monthly',
                },
                value: s.backupEveryDays,
                onChanged: (v) => context.read<SettingsCubit>().update(
                  (x) => x.copyWith(backupEveryDays: v),
                ),
              ),
              const SizedBox(height: SuSpace.s3),
              SuButton(
                key: const Key('backup-now'),
                label: 'Back up now',
                icon: LucideIcons.hardDriveUpload,
                onPressed: _busy ? null : () => _backupNow(s),
              ),
              if (_error != null)
                Padding(
                  padding: const EdgeInsets.only(top: SuSpace.s2),
                  child: Text(
                    _error!,
                    key: const Key('backup-error'),
                    style: SuType.subtle(c).copyWith(color: c.negative),
                  ),
                ),
              const SizedBox(height: SuSpace.s3),
              for (final b in _versions ?? const <BackupInfo>[])
                KeyedSubtree(
                  key: Key('backup-version-${b.name}'),
                  child: SuListTile(
                    title: _date(b.createdAt),
                    subtitle: '${(b.size / 1024).ceil()} KB',
                    trailing: SuButton(
                      key: Key('backup-restore-${b.name}'),
                      label: 'Restore',
                      kind: SuButtonKind.ghost,
                      onPressed: () => _restore(s, b),
                    ),
                  ),
                ),
            ],
          ],
        );
      },
    );
  }
}

class _RestoreDialog extends StatefulWidget {
  const _RestoreDialog({required this.service, required this.backup});
  final BackupService service;
  final BackupInfo backup;

  @override
  State<_RestoreDialog> createState() => _RestoreDialogState();
}

class _RestoreDialogState extends State<_RestoreDialog> {
  final _pw = TextEditingController();
  String? _error;
  bool _busy = false;

  @override
  void dispose() {
    _pw.dispose();
    super.dispose();
  }

  Future<void> _go() async {
    setState(() {
      _busy = true;
      _error = null;
    });
    try {
      await widget.service.restore(widget.backup, _pw.text);
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (mounted) {
        setState(() {
          _busy = false;
          _error = 'That password does not open this backup';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) => SuDialog(
    title: 'Restore this backup?',
    actions: [
      SuButton(
        label: 'Cancel',
        kind: SuButtonKind.secondary,
        onPressed: () => Navigator.of(context).pop(false),
      ),
      SuButton(
        key: const Key('restore-confirm'),
        label: 'Restore',
        onPressed: _busy ? null : _go,
      ),
    ],
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text(
          'Your vault is replaced by this copy. Changes made since then are lost on this device (the current file is kept as a local backup). Enter the master password that was in use when this backup was made.',
        ),
        const SizedBox(height: SuSpace.s3),
        SuTextField(
          key: const Key('restore-password'),
          controller: _pw,
          label: 'Master password',
          obscure: true,
          errorText: _error,
        ),
      ],
    ),
  );
}
