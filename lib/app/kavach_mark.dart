import 'package:flutter/widgets.dart';

/// Kavach means armour: three plates that together make a shield. Drawn on a
/// 1024 square; `tool/make_icons_test.dart` renders the app icons from it.
Path kavachMarkPath() => Path()
  ..moveTo(512, 190)
  ..cubicTo(600, 256, 690, 284, 790, 290)
  ..lineTo(790, 400)
  ..cubicTo(690, 396, 600, 372, 512, 318)
  ..cubicTo(424, 372, 334, 396, 234, 400)
  ..lineTo(234, 290)
  ..cubicTo(334, 284, 424, 256, 512, 190)
  ..close()
  ..moveTo(234, 450)
  ..cubicTo(334, 446, 424, 422, 512, 368)
  ..cubicTo(600, 422, 690, 446, 790, 450)
  ..lineTo(790, 560)
  ..cubicTo(788, 568, 788, 574, 787, 580)
  ..cubicTo(690, 574, 600, 550, 512, 496)
  ..cubicTo(424, 550, 334, 574, 237, 580)
  ..cubicTo(234, 567, 234, 556, 234, 540)
  ..close()
  ..moveTo(253, 630)
  ..cubicTo(345, 620, 428, 596, 512, 546)
  ..cubicTo(596, 596, 679, 620, 771, 630)
  ..cubicTo(735, 732, 640, 804, 512, 848)
  ..cubicTo(384, 804, 289, 732, 253, 630)
  ..close();

/// Paints the mark [height] tall in the middle of a [canvasSize] square.
void paintKavachMark(
  Canvas canvas,
  double canvasSize,
  double height,
  Color color,
) {
  final bounds = kavachMarkPath().getBounds();
  canvas
    ..save()
    ..translate(canvasSize / 2, canvasSize / 2)
    ..scale(height / bounds.height)
    ..translate(-bounds.center.dx, -bounds.center.dy)
    ..drawPath(kavachMarkPath(), Paint()..color = color)
    ..restore();
}

/// The mark beside the app's name. Decorative: the name says it.
class KavachMark extends StatelessWidget {
  const KavachMark({super.key, required this.size, required this.color});
  final double size;
  final Color color;

  @override
  Widget build(BuildContext context) =>
      CustomPaint(size: Size.square(size), painter: _Painter(color));
}

class _Painter extends CustomPainter {
  const _Painter(this.color);
  final Color color;

  @override
  void paint(Canvas canvas, Size size) =>
      paintKavachMark(canvas, size.width, size.width * .92, color);

  @override
  bool shouldRepaint(_Painter old) => old.color != color;
}
