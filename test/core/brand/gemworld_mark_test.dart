import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gemworld/core/brand/gemworld_mark.dart';

void main() {
  const rect = Rect.fromLTWH(0, 0, 200, 200);
  final path = GemWorldMarkPath.fit(rect);

  test('petal tips touch the target square', () {
    final b = path.getBounds();
    expect(b.left, closeTo(0, 0.01));
    expect(b.top, closeTo(0, 0.01));
    expect(b.right, closeTo(200, 0.01));
    expect(b.bottom, closeTo(200, 0.01));
  });

  test('core is solid, petal and ring windows are cut out', () {
    expect(path.fillType, PathFillType.evenOdd);
    expect(path.contains(const Offset(100, 100)), isTrue); // core
    expect(path.contains(const Offset(100, 40)), isFalse); // top petal window
    expect(path.contains(const Offset(100, 84)), isFalse); // ring window
    expect(path.contains(const Offset(100, 2)), isTrue); // top tip outline
    expect(path.contains(const Offset(10, 10)), isFalse); // outside
  });

  testWidgets('GemWorldMark paints at its size', (tester) async {
    await tester.pumpWidget(
      const Directionality(
        textDirection: TextDirection.ltr,
        child: Center(child: GemWorldMark(size: 32, semanticLabel: 'GemWorld')),
      ),
    );
    expect(tester.getSize(find.byType(GemWorldMark)), const Size(32, 32));
    expect(find.bySemanticsLabel('GemWorld'), findsOneWidget);
  });
}
