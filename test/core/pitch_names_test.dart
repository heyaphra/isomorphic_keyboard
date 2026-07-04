import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/core/pitch_names.dart';

void main() {
  group('pitch names (C3 = middle C)', () {
    test('pitch-class names', () {
      expect(pitchClassName(60), 'C');
      expect(pitchClassName(61), 'C#');
      expect(pitchClassName(37), 'C#');
    });

    test('flats variant', () {
      expect(pitchClassName(61, sharps: false), 'Db');
    });

    test('octave numbering: 36 -> C1, 48 -> C2, 60 -> C3', () {
      expect(noteNameWithOctave(36), 'C1');
      expect(noteNameWithOctave(48), 'C2');
      expect(noteNameWithOctave(60), 'C3');
    });

    test('octaveOf', () {
      expect(octaveOf(36), 1);
      expect(octaveOf(60), 3);
    });
  });
}
