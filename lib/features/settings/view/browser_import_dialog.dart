import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../../../app/services.dart';
import '../../transfer/browser_import.dart';
import '../../transfer/chromium_import.dart';

/// What the user chose in the browser-import dialog.
TextStyle _strong(SuColors c) =>
    SuType.body(c).copyWith(fontWeight: FontWeight.w600);

sealed class BrowserImportChoice {
  const BrowserImportChoice();
}

/// Read a Chromium browser directly (macOS).
class ImportDirectly extends BrowserImportChoice {
  const ImportDirectly(this.browserId);
  final String browserId;
}

/// Pick an exported CSV/JSON file (the existing file import).
class ImportFromFile extends BrowserImportChoice {
  const ImportFromFile();
}

/// Guides the user to bring passwords in from another browser: either read
/// directly (Edge/Chrome/Brave on macOS) or follow per-browser export steps.
class BrowserImportDialog extends StatefulWidget {
  const BrowserImportDialog({super.key});

  @override
  State<BrowserImportDialog> createState() => _BrowserImportDialogState();
}

class _BrowserImportDialogState extends State<BrowserImportDialog> {
  List<DetectedBrowser>? _detected;
  String? _expanded;

  @override
  void initState() {
    super.initState();
    _detect();
  }

  Future<void> _detect() async {
    final readers = context.read<AppServices>().browsers;
    if (!readers.isSupported) {
      setState(() => _detected = const []);
      return;
    }
    try {
      final d = await readers.detect();
      if (mounted) setState(() => _detected = d);
    } catch (_) {
      if (mounted) setState(() => _detected = const []);
    }
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    final detected = _detected;
    return SuDialog(
      title: 'Import from a browser',
      actions: [
        SuButton(
          key: const Key('browser-import-cancel'),
          label: 'Cancel',
          kind: SuButtonKind.secondary,
          onPressed: () => Navigator.of(context).pop(),
        ),
      ],
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        mainAxisSize: MainAxisSize.min,
        children: [
          if (detected == null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: SuSpace.s3),
              child: Text(
                'Looking for installed browsers…',
                style: SuType.body(c),
              ),
            )
          else ...[
            if (detected.isNotEmpty) ...[
              Text('Read directly from this Mac', style: _strong(c)),
              const SizedBox(height: SuSpace.s1),
              Text(
                'Kavach reads the saved logins itself. Your Mac will ask for '
                'permission for “security” to use the browser’s key. Choose Allow, not Always Allow.',
                style: SuType.caption(c),
              ),
              const SizedBox(height: SuSpace.s2),
              for (final b in detected)
                Padding(
                  padding: const EdgeInsets.only(bottom: SuSpace.s2),
                  child: SuButton(
                    key: Key('browser-direct-${b.id}'),
                    label:
                        'Import from ${b.label} (${b.loginCount} ${b.loginCount == 1 ? 'login' : 'logins'})',
                    icon: LucideIcons.download,
                    onPressed: () =>
                        Navigator.of(context).pop(ImportDirectly(b.id)),
                  ),
                ),
              const SizedBox(height: SuSpace.s3),
              Text('Or import an exported file', style: _strong(c)),
              const SizedBox(height: SuSpace.s2),
            ] else
              Padding(
                padding: const EdgeInsets.only(bottom: SuSpace.s2),
                child: Text(
                  'Pick your browser for the exact export steps, then choose the '
                  'file it saves.',
                  style: SuType.body(c),
                ),
              ),
            for (final g in BrowserGuide.all) _guideTile(c, g),
          ],
        ],
      ),
    );
  }

  Widget _guideTile(SuColors c, BrowserGuide g) {
    final open = _expanded == g.id;
    return Container(
      margin: const EdgeInsets.only(bottom: SuSpace.s1),
      decoration: BoxDecoration(border: Border.all(color: c.border)),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          SuButton(
            key: Key('browser-guide-${g.id}'),
            label: g.label,
            kind: SuButtonKind.ghost,
            icon: open ? LucideIcons.chevronDown : LucideIcons.chevronRight,
            onPressed: () => setState(() => _expanded = open ? null : g.id),
          ),
          if (open)
            Padding(
              padding: const EdgeInsets.fromLTRB(
                SuSpace.s3,
                0,
                SuSpace.s3,
                SuSpace.s3,
              ),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  for (var i = 0; i < g.steps.length; i++)
                    Padding(
                      padding: const EdgeInsets.only(bottom: SuSpace.s1),
                      child: Text(
                        '${i + 1}. ${g.steps[i]}',
                        style: SuType.body(c),
                      ),
                    ),
                  if (g.note != null) ...[
                    const SizedBox(height: SuSpace.s1),
                    Text(g.note!, style: SuType.caption(c)),
                  ],
                  const SizedBox(height: SuSpace.s2),
                  SuButton(
                    key: Key('browser-file-${g.id}'),
                    label: 'Choose the exported file…',
                    icon: LucideIcons.upload,
                    kind: SuButtonKind.tertiary,
                    onPressed: () =>
                        Navigator.of(context).pop(const ImportFromFile()),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
