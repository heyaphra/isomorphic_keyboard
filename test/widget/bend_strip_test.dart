import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/ui/bend_strip.dart';

Future<List<double>> _pumpStrip(WidgetTester tester) async {
  final bends = <double>[];
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BendStrip(onBend: bends.add),
            const Expanded(child: SizedBox()),
          ],
        ),
      ),
    ),
  );
  return bends;
}

void main() {
  testWidgets('touch near the top sends a strong positive bend', (
    tester,
  ) async {
    final bends = await _pumpStrip(tester);
    final box = tester.getRect(find.byType(BendStrip));
    final gesture = await tester.startGesture(
      Offset(box.center.dx, box.top + 5),
    );
    await tester.pump();

    expect(bends, isNotEmpty);
    expect(bends.last, greaterThan(0.5));

    await gesture.up();
    await tester.pumpAndSettle();
    // Spring-back ends exactly at center.
    expect(bends.last, 0.0);
  });

  testWidgets('a touch at dead center is coalesced (no bend emitted)', (
    tester,
  ) async {
    final bends = await _pumpStrip(tester);
    final box = tester.getRect(find.byType(BendStrip));
    final gesture = await tester.startGesture(box.center);
    await tester.pump();

    expect(bends, isEmpty); // center == 8192 == initial, deduped

    await gesture.up();
    await tester.pumpAndSettle();
    expect(bends, isEmpty); // already centered, nothing to spring back
  });

  testWidgets('dragging down produces a negative bend', (tester) async {
    final bends = await _pumpStrip(tester);
    final box = tester.getRect(find.byType(BendStrip));
    final gesture = await tester.startGesture(box.center);
    await tester.pump();
    await gesture.moveTo(Offset(box.center.dx, box.bottom - 5));
    await tester.pump();

    expect(bends.last, lessThan(-0.5));
    await gesture.up();
  });
}
