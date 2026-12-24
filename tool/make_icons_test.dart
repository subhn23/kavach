// Regenerates the app icons: flutter test tool/make_icons_test.dart
import 'dart:io';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:sutra_ui/sutra_ui.dart';

const green = Color(0xFF0A8500);

/// The Lucide "shield-check" mark the app shows, on its 24x24 grid.
void mark(Canvas c, double size, double span) {
  c.save();
  c.translate((size - span) / 2, (size - span) / 2);
  c.scale(span / 24);
  final pen = Paint()
    ..color = const Color(0xFFFFFFFF)
    ..style = PaintingStyle.stroke
    ..strokeWidth = 2
    ..strokeCap = StrokeCap.round
    ..strokeJoin = StrokeJoin.round;
  const r = Radius.circular(1);
  final shield = Path()
    ..moveTo(20, 13)
    ..cubicTo(20, 18, 16.5, 20.5, 12.34, 21.95)
    ..arcToPoint(const Offset(11.67, 21.94), radius: r)
    ..cubicTo(7.5, 20.5, 4, 18, 4, 13)
    ..lineTo(4, 6)
    ..arcToPoint(const Offset(5, 5), radius: r)
    ..cubicTo(7, 5, 9.5, 3.8, 11.24, 2.28)
    ..arcToPoint(const Offset(12.76, 2.28), radius: const Radius.circular(1.17))
    ..cubicTo(14.51, 3.81, 17, 5, 19, 5)
    ..arcToPoint(const Offset(20, 6), radius: r)
    ..close();
  c.drawPath(shield, pen);
  c.drawPath(
    Path()
      ..moveTo(9, 12)
      ..lineTo(11, 14)
      ..lineTo(15, 10),
    pen,
  );
  c.restore();
}

Future<void> png(
  String path,
  int size,
  void Function(Canvas, double) draw,
) async {
  final rec = ui.PictureRecorder();
  final canvas = Canvas(rec)..scale(size / 1024);
  draw(canvas, 1024);
  final image = await rec.endRecording().toImage(size, size);
  final data = await image.toByteData(format: ui.ImageByteFormat.png);
  File(path)
    ..createSync(recursive: true)
    ..writeAsBytesSync(data!.buffer.asUint8List());
}

void main() {
  testWidgets('write icons', (t) async {
    await t.runAsync(() async {
      final fill = Paint()..color = green;
      // macOS: a rounded square inset on a transparent canvas.
      for (final s in [16, 32, 64, 128, 256, 512, 1024]) {
        await png(
          'macos/Runner/Assets.xcassets/AppIcon.appiconset/app_icon_$s.png',
          s,
          (c, w) {
            c.drawRRect(
              RRect.fromLTRBR(100, 100, 924, 924, const Radius.circular(185)),
              fill,
            );
            mark(c, w, 560);
          },
        );
      }
      const densities = {
        'mdpi': 1.0,
        'hdpi': 1.5,
        'xhdpi': 2.0,
        'xxhdpi': 3.0,
        'xxxhdpi': 4.0,
      };
      for (final MapEntry(:key, :value) in densities.entries) {
        final dir = 'android/app/src/main/res/mipmap-$key';
        // Android 7 and older: one per accent preset, cobalt the default.
        for (final p in SuAccents.all) {
          final name = p.id == SuAccents.cobalt.id
              ? 'ic_launcher'
              : 'ic_launcher_${p.id}';
          await png('$dir/$name.png', (48 * value).round(), (c, w) {
            c.drawCircle(
              Offset(w / 2, w / 2),
              w * .46,
              Paint()..color = p.seed,
            );
            mark(c, w, 600);
          });
        }
        // Android 8+: the launcher masks and colours the background itself.
        await png(
          '$dir/ic_launcher_foreground.png',
          (108 * value).round(),
          (c, w) => mark(c, w, 520),
        );
      }
    });
  });
}
