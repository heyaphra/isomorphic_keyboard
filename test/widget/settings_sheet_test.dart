import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/app_state.dart';
import 'package:isomorphic_keyboard/app/midi_connection.dart';
import 'package:isomorphic_keyboard/midi/midi_sink.dart';
import 'package:isomorphic_keyboard/midi/network_midi_initiator.dart';
import 'package:isomorphic_keyboard/ui/settings_sheet.dart';

Future<AppState> _pumpSheet(WidgetTester tester) async {
  final state = AppState();
  final conn = MidiConnection(CoreMidiSink(), MethodChannelNetworkMidiInitiator());
  await tester.pumpWidget(
    MaterialApp(
      home: Scaffold(
        body: SettingsSheet(state: state, connection: conn),
      ),
    ),
  );
  return state;
}

void main() {
  testWidgets('toggling "Show note labels" updates AppState', (tester) async {
    final state = await _pumpSheet(tester);
    expect(state.showLabels, isFalse);

    await tester.ensureVisible(find.text('Show note labels'));
    await tester.tap(find.text('Show note labels'));
    await tester.pump();

    expect(state.showLabels, isTrue);
  });

  testWidgets('root highlight defaults on and can be turned off', (
    tester,
  ) async {
    final state = await _pumpSheet(tester);
    expect(state.rootHighlight, isTrue);

    await tester.ensureVisible(find.text('Highlight root pads'));
    await tester.tap(find.text('Highlight root pads'));
    await tester.pump();

    expect(state.rootHighlight, isFalse);
  });

  testWidgets('octave + in the sheet shifts the layout base by 12', (
    tester,
  ) async {
    final state = await _pumpSheet(tester);
    expect(state.layout.base, 36);

    final addButton = find.widgetWithIcon(IconButton, Icons.add).first;
    await tester.ensureVisible(addButton);
    await tester.tap(addButton);
    await tester.pump();

    expect(state.layout.base, 48);
  });
}
