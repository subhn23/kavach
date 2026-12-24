import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../settings/settings_cubit.dart';
import '../browser_bridge.dart';
import 'browser_host.dart';

/// Settings for the desktop browser extension.
class BrowserSettings extends StatefulWidget {
  const BrowserSettings({super.key});

  @override
  State<BrowserSettings> createState() => _BrowserSettingsState();
}

class _BrowserSettingsState extends State<BrowserSettings> {
  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    context.dependOnInheritedWidgetOfExactType<BrowserPairings>();
    final cubit = context.watch<SettingsCubit>();
    final repo = context.read<AppServices>().repository;
    final s = cubit.state;
    final paired = repo.isUnlocked
        ? BrowserBridge.pairedIn(repo)
        : const <String>[];
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SuSwitchTile(
          key: const Key('set-browser'),
          label: 'Browser extension',
          value: s.browserExtension,
          onChanged: (v) =>
              cubit.update((x) => x.copyWith(browserExtension: v)),
        ),
        Text(
          'Fills and saves passwords in Chrome and Edge while Kavach is unlocked. Setup: docs/browser-extension.md.',
          style: SuType.caption(c),
        ),
        if (s.browserExtension && s.lockOnBackground) ...[
          const SizedBox(height: SuSpace.s3),
          SuNotification(
            key: const Key('browser-lock-warning'),
            status: SuStatus.warning,
            title: 'Leaving Kavach locks it',
            message: 'The extension stops working once Kavach locks, which can happen when the browser covers it. Idle auto-lock still applies if you keep it unlocked.',
            actionLabel: 'Keep unlocked',
            onAction: () =>
                cubit.update((x) => x.copyWith(lockOnBackground: false)),
          ),
        ],
        if (paired.isNotEmpty) ...[
          const SizedBox(height: SuSpace.s3),
          Text('Paired: ${paired.join(', ')}', style: SuType.body(c)),
          const SizedBox(height: SuSpace.s2),
          SuButton(
            key: const Key('browser-forget'),
            label: 'Forget all',
            kind: SuButtonKind.tertiary,
            onPressed: () async {
              await repo.setMeta(BrowserBridge.metaKey, null);
              if (mounted) setState(() {});
            },
          ),
        ],
      ],
    );
  }
}
