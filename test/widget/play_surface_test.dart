import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/play_surface.dart';

void main() {
  testWidgets('PlaySurface builds and renders the pad grid', (tester) async {
    await tester.pumpWidget(
      const MaterialApp(home: PlaySurface(autoConnect: false)),
    );
    // The CustomPaint that hosts GridPainter is present (alongside framework
    // CustomPaints), and the tree built without throwing.
    expect(find.byType(CustomPaint), findsWidgets);
  });
}
