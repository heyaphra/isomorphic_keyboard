import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/app_state.dart';
import 'package:isomorphic_keyboard/app/pressed_cells.dart';
import 'package:isomorphic_keyboard/midi/midi_sink.dart';
import 'package:isomorphic_keyboard/ui/pad_grid.dart';

class _CaptureSink implements MidiSink {
  _CaptureSink(this.out);
  final List<List<int>> out;
  @override
  void send(List<int> bytes) => out.add(bytes);
}

void main() {
  // 800x600 default surface, 8x8 grid -> cellW 100, cellH 75.
  Future<({AppState state, PressedCells pressed, List<List<int>> sent})> pump(
    WidgetTester tester,
  ) async {
    final sent = <List<int>>[];
    final state = AppState()..attachSink(_CaptureSink(sent));
    final pressed = PressedCells();
    await tester.pumpWidget(
      MaterialApp(
        home: Scaffold(
          body: PadGrid(state: state, pressed: pressed),
        ),
      ),
    );
    return (state: state, pressed: pressed, sent: sent);
  }

  testWidgets('bottom-left pad sounds the base note and lights up', (
    tester,
  ) async {
    final h = await pump(tester);
    final box = tester.getRect(find.byType(PadGrid));
    final gesture = await tester.startGesture(
      Offset(box.left + 40, box.bottom - 40), // col 0, row 0 -> note 36
    );
    await tester.pump();

    expect(h.pressed.count, 1);
    expect(h.state.activeVoiceCount, 1);
    expect(h.sent, [
      [0x90, 36, 100],
    ]);

    await gesture.up();
    await tester.pump();

    expect(h.pressed.count, 0);
    expect(h.state.activeVoiceCount, 0);
    expect(h.sent, [
      [0x90, 36, 100],
      [0x80, 36, 0],
    ]);
  });

  testWidgets('movement after capture does not retrigger', (tester) async {
    final h = await pump(tester);
    final box = tester.getRect(find.byType(PadGrid));
    final gesture = await tester.startGesture(
      Offset(box.left + 40, box.bottom - 40), // note 36
    );
    await tester.pump();
    await gesture.moveTo(Offset(box.left + 140, box.bottom - 40)); // over col 1
    await tester.pump();

    // Still exactly one note-on; no new note from the slide.
    expect(h.sent, [
      [0x90, 36, 100],
    ]);
    expect(h.pressed.count, 1);

    await gesture.up();
    await tester.pump();
    expect(h.sent.last, [0x80, 36, 0]);
  });

  testWidgets('two fingers sound a two-note chord', (tester) async {
    final h = await pump(tester);
    final box = tester.getRect(find.byType(PadGrid));
    final g1 = await tester.startGesture(
      Offset(box.left + 40, box.bottom - 40), // note 36
    );
    final g2 = await tester.startGesture(
      Offset(box.left + 140, box.bottom - 40), // col 1, row 0 -> note 37
    );
    await tester.pump();

    expect(h.state.activeVoiceCount, 2);
    expect(h.pressed.count, 2);
    expect(h.sent, [
      [0x90, 36, 100],
      [0x90, 37, 100],
    ]);

    await g1.up();
    await g2.up();
  });
}
