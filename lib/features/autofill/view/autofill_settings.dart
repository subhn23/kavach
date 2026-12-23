import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';

/// Settings card: is Kavach the phone's autofill service, and a button to
/// change that in Android settings.
class AutofillSettings extends StatefulWidget {
  const AutofillSettings({super.key});

  @override
  State<AutofillSettings> createState() => _AutofillSettingsState();
}

class _AutofillSettingsState extends State<AutofillSettings>
    with WidgetsBindingObserver {
  bool? _enabled;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _check();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Re-check when the user comes back from Android settings.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed) _check();
  }

  Future<void> _check() async {
    bool v;
    try {
      v = await context.read<AppServices>().autofill.isEnabled();
    } catch (_) {
      v = false;
    }
    if (mounted) setState(() => _enabled = v);
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final on = _enabled == true;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            SuTag(
              key: const Key('autofill-status'),
              label: on ? 'On' : 'Off',
              status: on ? SuStatus.success : SuStatus.warning,
            ),
            const SizedBox(width: SuSpace.s3),
            Expanded(
              child: Text(
                on ? 'Kavach fills and saves passwords in apps and browsers.' : 'Let Kavach fill passwords in other apps and offer to save new ones.',
                style: SuType.body(c),
              ),
            ),
          ],
        ),
        const SizedBox(height: SuSpace.s3),
        SuButton(
          key: const Key('autofill-open'),
          label: on
              ? 'Change in Android settings'
              : 'Turn on in Android settings',
          kind: SuButtonKind.tertiary,
          onPressed: () => context.read<AppServices>().autofill.openSettings(),
        ),
        const SizedBox(height: SuSpace.s2),
        Text(
          'In Chrome, also turn on Settings › Autofill services › "Autofill using another service".',
          style: SuType.caption(c),
        ),
      ],
    );
  }
}
