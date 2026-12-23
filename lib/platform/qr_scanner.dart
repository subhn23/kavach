import 'package:flutter/widgets.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:sutra_ui/sutra_ui.dart';

import '../core/platform/gateways.dart';

/// Full-screen camera view that returns the first QR code it reads.
class CameraQrScanner implements QrScanner {
  @override
  Future<String?> scan(BuildContext context) => Navigator.of(context)
      .push<String>(
        PageRouteBuilder(
          opaque: true,
          pageBuilder: (_, _, _) => const _ScanPage(),
        ),
      );
}

class _ScanPage extends StatefulWidget {
  const _ScanPage();
  @override
  State<_ScanPage> createState() => _ScanPageState();
}

class _ScanPageState extends State<_ScanPage> {
  final _controller = MobileScannerController(
    formats: const [BarcodeFormat.qrCode],
  );
  bool _done = false;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final c = SuTheme.of(context);
    return ColoredBox(
      color: c.background,
      child: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(SuSpace.s3),
              child: Row(
                children: [
                  Expanded(
                    child: Text('Scan a QR code', style: SuType.heading(c)),
                  ),
                  SuButton(
                    key: const Key('scan-cancel'),
                    label: 'Cancel',
                    kind: SuButtonKind.tertiary,
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            Expanded(
              child: MobileScanner(
                controller: _controller,
                onDetect: (capture) {
                  if (_done) return;
                  final v = capture.barcodes
                      .map((b) => b.rawValue)
                      .whereType<String>()
                      .firstOrNull;
                  if (v == null) return;
                  _done = true;
                  Navigator.of(context).pop(v);
                },
                errorBuilder: (_, e) => Center(
                  child: Padding(
                    padding: const EdgeInsets.all(SuSpace.s5),
                    child: Text(
                      'The camera is not available. Allow camera access in system settings, or enter the details by hand.',
                      style: SuType.subtle(c),
                      textAlign: TextAlign.center,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
