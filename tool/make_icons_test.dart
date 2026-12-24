// Regenerates the app icons: flutter test tool/make_icons_test.dart
import 'dart:io';
import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/painting.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/kavach_mark.dart';
import 'package:sutra_ui/sutra_ui.dart';

const green = Color(0xFF0A8500);
const white = Color(0xFFFFFFFF);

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

List<int> ico(List<int> sizes, List<List<int>> images) {
  final head = ByteData(6 + 16 * sizes.length)
    ..setUint16(2, 1, Endian.little)
    ..setUint16(4, sizes.length, Endian.little);
  var offset = head.lengthInBytes;
  for (var i = 0; i < sizes.length; i++) {
    final at = 6 + 16 * i;
    head
      ..setUint8(at, sizes[i] % 256) // 0 means 256.
      ..setUint8(at + 1, sizes[i] % 256)
      ..setUint16(at + 4, 1, Endian.little)
      ..setUint16(at + 6, 32, Endian.little)
      ..setUint32(at + 8, images[i].length, Endian.little)
      ..setUint32(at + 12, offset, Endian.little);
    offset += images[i].length;
  }
  return [...head.buffer.asUint8List(), for (final image in images) ...image];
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
            paintKavachMark(c, w, 530, white);
          },
        );
      }
      // Windows: one .ico holding a PNG per size.
      const sizes = [16, 32, 48, 256];
      final images = <List<int>>[];
      for (final s in sizes) {
        final path = '${Directory.systemTemp.path}/kavach_ico_$s.png';
        await png(path, s, (c, w) {
          c.drawRRect(
            RRect.fromLTRBR(32, 32, 992, 992, const Radius.circular(215)),
            fill,
          );
          paintKavachMark(c, w, 640, white);
        });
        images.add(File(path).readAsBytesSync());
        File(path).deleteSync();
      }
      File('windows/runner/resources/app_icon.ico')
          .writeAsBytesSync(ico(sizes, images));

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
            paintKavachMark(c, w, 560, white);
          });
        }
        // Android 8+: the launcher masks and colours the background itself.
        await png(
          '$dir/ic_launcher_foreground.png',
          (108 * value).round(),
          // Inside the 66/108 safe circle the launcher never cuts.
          (c, w) => paintKavachMark(c, w, 460, white),
        );
      }
    });
  });
}
