import 'package:flutter/widgets.dart';
import 'package:qr/qr.dart';

/// A QR code, always dark on white with a quiet zone so cameras read it in
/// either theme.
class QrCodeView extends StatelessWidget {
  const QrCodeView(this.data, {super.key, this.size = 260});

  final String data;
  final double size;

  @override
  Widget build(BuildContext context) => Semantics(
    label: 'Pairing QR code',
    child: CustomPaint(size: Size.square(size), painter: _QrPainter(data)),
  );
}

class _QrPainter extends CustomPainter {
  _QrPainter(this.data);
  final String data;

  @override
  void paint(Canvas canvas, Size size) {
    final image = QrImage(QrCode(payload: QrPayload.fromString(data)));
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFFFFFFFF),
    );
    final n = image.moduleCount;
    final cell = size.width / (n + 8);
    final ink = Paint()
      ..color = const Color(0xFF000000)
      ..isAntiAlias = false;
    for (var y = 0; y < n; y++) {
      for (var x = 0; x < n; x++) {
        if (image.isDark(y, x)) {
          canvas.drawRect(
            Rect.fromLTWH((x + 4) * cell, (y + 4) * cell, cell + .5, cell + .5),
            ink,
          );
        }
      }
    }
  }

  @override
  bool shouldRepaint(_QrPainter old) => old.data != data;
}
