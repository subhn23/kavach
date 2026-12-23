import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../core/platform/gateways.dart';
import '../sync_cubit.dart';
import 'qr_code.dart';

class SyncPage extends StatefulWidget {
  const SyncPage({super.key, this.scanner});

  /// Null when this device cannot scan QR codes.
  final QrScanner? scanner;

  @override
  State<SyncPage> createState() => _SyncPageState();
}

class _SyncPageState extends State<SyncPage> {
  final _address = TextEditingController();
  bool _dialogOpen = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  String _when(DateTime? t) {
    if (t == null) return 'Never synced';
    final l = t.toLocal();
    String two(int n) => n.toString().padLeft(2, '0');
    return 'Last sync ${l.year}-${two(l.month)}-${two(l.day)} ${two(l.hour)}:${two(l.minute)}';
  }

  Future<void> _scan() async {
    final cubit = context.read<SyncCubit>();
    final text = await widget.scanner!.scan(context);
    if (text != null) await cubit.scanned(text);
  }

  Future<void> _showPairing(BuildContext context, PendingPairing p) async {
    if (_dialogOpen) return;
    _dialogOpen = true;
    final cubit = context.read<SyncCubit>();
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Pair with ${p.peerName}?',
        actions: [
          SuButton(
            key: const Key('pair-decline'),
            label: p.code.isEmpty ? 'Decline' : 'Codes differ',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('pair-approve'),
            label: p.code.isEmpty ? 'Pair' : 'Codes match',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: p.code.isEmpty
            ? const Text(
                'It scanned your QR code. Pairing shares your whole vault with it, so only continue if that was you.',
              )
            : Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                mainAxisSize: MainAxisSize.min,
                children: [
                  const Text(
                    'Check that the other device shows exactly this code. If it does not, someone may be intercepting the connection: choose "Codes differ".',
                  ),
                  const SizedBox(height: SuSpace.s4),
                  Text(
                    '${p.code.substring(0, 3)} ${p.code.substring(3)}',
                    key: const Key('pair-code'),
                    style: SuType.display(SuTheme.of(ctx))
                        .copyWith(letterSpacing: 4),
                  ),
                ],
              ),
      ),
    );
    _dialogOpen = false;
    cubit.answer(ok == true);
  }

  Future<void> _revoke(BuildContext context, String id, String name) async {
    final cubit = context.read<SyncCubit>();
    final ok = await showSuDialog<bool>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Remove $name?',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(false),
          ),
          SuButton(
            key: const Key('confirm-revoke'),
            label: 'Remove',
            onPressed: () => Navigator.of(ctx).pop(true),
          ),
        ],
        child: const Text(
          'This device will no longer sync with it. Its copy of the vault is not erased: if the device is lost, change your master password.',
        ),
      ),
    );
    if (ok == true) await cubit.revoke(id);
  }

  Future<void> _rename(BuildContext context, String current) async {
    final cubit = context.read<SyncCubit>();
    final ctrl = TextEditingController(text: current);
    final name = await showSuDialog<String>(
      context,
      builder: (ctx) => SuDialog(
        title: 'Device name',
        actions: [
          SuButton(
            label: 'Cancel',
            kind: SuButtonKind.secondary,
            onPressed: () => Navigator.of(ctx).pop(),
          ),
          SuButton(
            key: const Key('sync-rename-save'),
            label: 'Save',
            onPressed: () => Navigator.of(ctx).pop(ctrl.text),
          ),
        ],
        child: SuTextField(
          key: const Key('sync-rename-field'),
          controller: ctrl,
          label: 'Name',
          autofocus: true,
        ),
      ),
    );
    ctrl.dispose();
    if (name != null) await cubit.rename(name);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return BlocConsumer<SyncCubit, SyncViewState>(
      listenWhen: (a, b) =>
          a.pairing != b.pairing ||
          (b.message != null && a.message != b.message),
      listener: (context, s) {
        if (s.pairing != null) _showPairing(context, s.pairing!);
        if (s.message != null) {
          showSuToast(
            context,
            s.message!,
            status: s.messageIsError ? SuStatus.error : SuStatus.success,
            duration: const Duration(seconds: 3),
          );
          context.read<SyncCubit>().dismissMessage();
        }
      },
      builder: (context, s) {
        final cubit = context.read<SyncCubit>();
        if (!s.available) {
          return Center(
            key: const Key('sync-unavailable'),
            child: Text(
              'Sync is not available on this device.',
              style: SuType.subtle(c),
            ),
          );
        }
        final trustedIds = {for (final p in s.peers) p.id};
        return Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 720),
            child: ListView(
              padding: const EdgeInsets.all(SuSpace.s4),
              children: [
                Text('Sync', style: SuType.title(c)),
                const SizedBox(height: SuSpace.s1),
                Text(
                  'Devices on the same Wi-Fi sync directly, end-to-end encrypted. Nothing goes through the internet.',
                  style: SuType.subtle(c),
                ),
                const SizedBox(height: SuSpace.s4),
                SuCard(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      SuSwitchTile(
                        key: const Key('sync-toggle'),
                        label: 'Visible to my other devices',
                        value: s.running,
                        onChanged: cubit.setRunning,
                      ),
                      if (s.running && s.myName != null) ...[
                        const SizedBox(height: SuSpace.s3),
                        Row(
                          children: [
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    s.myName!,
                                    key: const Key('sync-me-name'),
                                    style: SuType.heading(c),
                                  ),
                                  Text(
                                    'Key ${s.myId!.substring(0, 8)} · port ${s.port}',
                                    key: const Key('sync-me-id'),
                                    style: SuType.code(c)
                                        .copyWith(color: c.textSubtle),
                                  ),
                                ],
                              ),
                            ),
                            SuButton(
                              key: const Key('sync-rename'),
                              label: 'Rename',
                              kind: SuButtonKind.ghost,
                              onPressed: () => _rename(context, s.myName!),
                            ),
                          ],
                        ),
                      ],
                    ],
                  ),
                ),
                const _Heading('Pair with a QR code'),
                Text(
                  'Show the code on one device and scan it with the other. Both must be on the same Wi-Fi.',
                  style: SuType.subtle(c),
                ),
                const SizedBox(height: SuSpace.s3),
                Wrap(
                  spacing: SuSpace.s2,
                  runSpacing: SuSpace.s2,
                  children: [
                    SuButton(
                      key: Key(s.offer == null ? 'qr-show' : 'qr-hide'),
                      label: s.offer == null ? 'Show QR code' : 'Hide QR code',
                      kind: SuButtonKind.secondary,
                      onPressed: s.offer == null ? cubit.showQr : cubit.hideQr,
                    ),
                    if (widget.scanner != null)
                      SuButton(
                        key: const Key('qr-scan'),
                        label: 'Scan QR code',
                        onPressed: s.busy ? null : _scan,
                      ),
                  ],
                ),
                if (s.offer != null) ...[
                  const SizedBox(height: SuSpace.s3),
                  Align(
                    alignment: Alignment.centerLeft,
                    child: QrCodeView(s.offer!, key: const Key('qr-code')),
                  ),
                  const SizedBox(height: SuSpace.s2),
                  Text(
                    'Valid once, for 2 minutes. Anyone who scans it can ask to pair.',
                    style: SuType.caption(c),
                  ),
                ],
                if (s.running) ...[
                  const _Heading('Nearby'),
                  if (s.nearby.isEmpty)
                    Text(
                      'Looking for devices… Open Kavach on the other device and turn on sync there too.',
                      key: const Key('nearby-empty'),
                      style: SuType.subtle(c),
                    ),
                  for (final d in s.nearby)
                    KeyedSubtree(
                      key: Key('nearby-${d.id}'),
                      child: SuListTile(
                        leading: SuAvatar(name: d.name),
                        title: d.name,
                        subtitle: d.address.address,
                        trailing: SuButton(
                          key: Key('nearby-sync-${d.id}'),
                          label: trustedIds.contains(d.id) ? 'Sync' : 'Pair',
                          kind: SuButtonKind.tertiary,
                          onPressed: s.busy ? null : () => cubit.syncNearby(d),
                        ),
                      ),
                    ),
                  const SizedBox(height: SuSpace.s3),
                  Row(
                    crossAxisAlignment: CrossAxisAlignment.end,
                    children: [
                      Expanded(
                        child: SuTextField(
                          key: const Key('sync-address'),
                          controller: _address,
                          label: 'Or connect by address',
                          hint: '192.168.1.20:53320',
                        ),
                      ),
                      const SizedBox(width: SuSpace.s2),
                      SuButton(
                        key: const Key('sync-connect'),
                        label: 'Connect',
                        kind: SuButtonKind.secondary,
                        onPressed: s.busy
                            ? null
                            : () => cubit.syncAddress(_address.text),
                      ),
                    ],
                  ),
                  if (s.busy) ...[
                    const SizedBox(height: SuSpace.s3),
                    const Row(
                      key: Key('sync-busy'),
                      children: [
                        SuSpinner(),
                        SizedBox(width: SuSpace.s2),
                        Text('Syncing…'),
                      ],
                    ),
                  ],
                ],
                const _Heading('Trusted devices'),
                if (s.peers.isEmpty)
                  Text(
                    'None yet.',
                    key: const Key('peers-empty'),
                    style: SuType.subtle(c),
                  ),
                for (final p in s.peers)
                  KeyedSubtree(
                    key: Key('peer-${p.id}'),
                    child: SuListTile(
                      leading: SuAvatar(name: p.name),
                      title: p.name,
                      subtitle: _when(p.lastSync),
                      trailing: SuIconButton(
                        key: Key('peer-revoke-${p.id}'),
                        icon: LucideIcons.trash,
                        semanticLabel: 'Remove device',
                        onPressed: () => _revoke(context, p.id, p.name),
                      ),
                    ),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _Heading extends StatelessWidget {
  const _Heading(this.text);
  final String text;
  @override
  Widget build(BuildContext context) => Padding(
    padding: const EdgeInsets.only(top: SuSpace.s5, bottom: SuSpace.s2),
    child: Text(text, style: SuType.heading(SuTheme.of(context))),
  );
}
