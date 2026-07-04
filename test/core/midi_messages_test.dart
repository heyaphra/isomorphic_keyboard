import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/core/midi.dart';

void main() {
  group('MidiMessages encoding', () {
    test('noteOn packs status|channel, note, velocity', () {
      expect(MidiMessages.noteOn(60, 100), [0x90, 60, 100]);
      expect(MidiMessages.noteOn(60, 100, channel: 1), [0x91, 60, 100]);
    });

    test('noteOff uses 0x80 with velocity 0', () {
      expect(MidiMessages.noteOff(60), [0x80, 60, 0]);
    });

    test('controlChange packs 0xB0, controller, value', () {
      expect(MidiMessages.controlChange(120, 0), [0xB0, 120, 0]);
    });

    test('masks note and velocity to 7 bits', () {
      expect(MidiMessages.noteOn(200, 200), [0x90, 200 & 0x7F, 200 & 0x7F]);
    });

    test('pitchBend center 8192 -> LSB 0, MSB 64', () {
      expect(MidiMessages.pitchBend(8192), [0xE0, 0, 64]);
    });

    test('pitchBend clamps to 0..16383', () {
      expect(MidiMessages.pitchBend(-5), [0xE0, 0, 0]);
      expect(MidiMessages.pitchBend(99999), [0xE0, 127, 127]);
    });

    test('bendValueFromNormalized maps -1 / 0 / 1', () {
      expect(MidiMessages.bendValueFromNormalized(0.0), 8192);
      expect(MidiMessages.bendValueFromNormalized(1.0), 16383);
      expect(MidiMessages.bendValueFromNormalized(-1.0), 1);
    });

    test('bendValueFromNormalized clamps out of range', () {
      expect(MidiMessages.bendValueFromNormalized(2.0), 16383);
      expect(MidiMessages.bendValueFromNormalized(-2.0), 1);
    });

    test('setBendRangeRpn emits the RPN 0 sequence in order', () {
      expect(MidiMessages.setBendRangeRpn(2), [
        [0xB0, 101, 0],
        [0xB0, 100, 0],
        [0xB0, 6, 2],
        [0xB0, 38, 0],
        [0xB0, 101, 127],
        [0xB0, 100, 127],
      ]);
    });
  });
}
