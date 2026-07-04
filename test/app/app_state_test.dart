import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/app_state.dart';
import 'package:isomorphic_keyboard/midi/midi_sink.dart';

class _CaptureSink implements MidiSink {
  _CaptureSink(this.out);
  final List<List<int>> out;
  @override
  void send(List<int> bytes) => out.add(bytes);
}

void main() {
  late List<List<int>> sent;
  late AppState state;

  setUp(() {
    sent = [];
    state = AppState()..attachSink(_CaptureSink(sent));
  });

  test('noteDown sends note-on at the default velocity 100', () {
    state.noteDown(1, 0, 0); // base 36
    expect(sent, [
      [0x90, 36, 100],
    ]);
    expect(state.activeVoiceCount, 1);
  });

  test('panic clears voices and sends the full panic sequence', () {
    state.noteDown(1, 0, 0); // 36
    state.noteDown(2, 1, 0); // 37
    sent.clear();
    state.panic();
    expect(sent, [
      [0x80, 36, 0],
      [0x80, 37, 0],
      [0xB0, 120, 0],
      [0xB0, 123, 0],
      [0xE0, 0, 64],
    ]);
    expect(state.activeVoiceCount, 0);
  });

  test('shiftOctave moves the layout base by 12 per octave', () {
    expect(state.layout.base, 36);
    state.shiftOctave(1);
    expect(state.layout.base, 48);
    state.shiftOctave(-2);
    expect(state.layout.base, 24);
  });

  test('setVelocity clamps to 1..127 and applies to new notes', () {
    state.setVelocity(64);
    state.noteDown(1, 0, 0);
    expect(sent, [
      [0x90, 36, 64],
    ]);
    state.setVelocity(999);
    expect(state.velocity, 127);
  });

  test('setBaseNote rebuilds the layout, octave shift still applies', () {
    state.setBaseNote(40);
    expect(state.layout.base, 40);
    state.shiftOctave(1);
    expect(state.layout.base, 52);
  });

  test('setBendRange emits the RPN sensitivity sequence', () {
    state.setBendRange(2);
    expect(sent, [
      [0xB0, 101, 0],
      [0xB0, 100, 0],
      [0xB0, 6, 2],
      [0xB0, 38, 0],
      [0xB0, 101, 127],
      [0xB0, 100, 127],
    ]);
  });
}
