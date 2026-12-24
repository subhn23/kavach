import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:kavach/app/kavach_mark.dart';

void main() {
  test('three separate plates, mirrored left to right', () {
    final path = kavachMarkPath();
    expect(path.computeMetrics().length, 3);
    final b = path.getBounds();
    expect(b.center.dx, closeTo(512, 1));
    for (final y in [300.0, 480.0, 700.0]) {
      expect(path.contains(Offset(400, y)), path.contains(Offset(624, y)));
      expect(path.contains(Offset(512, y)), isTrue, reason: 'plate at $y');
    }
  });

  testWidgets('takes the space of an icon', (t) async {
    await t.pumpWidget(
      const Center(child: KavachMark(size: 26, color: Color(0xFF0A8500))),
    );
    expect(t.getSize(find.byType(KavachMark)), const Size(26, 26));
  });
}
