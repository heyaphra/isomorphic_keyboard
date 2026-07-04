import 'package:flutter_test/flutter_test.dart';
// Adjust the import to your package name after `flutter create`.
import 'package:isomorphic_keyboard/core/iso_layout.dart';

void main() {
  group('IsoLayout — Push 8x8, fourths, chromatic', () {
    const layout = IsoLayout(); // base 36, dCol 1, dRow 5, 8x8

    test('origin is the base note', () {
      expect(layout.noteAt(0, 0), 36);
    });

    test('one column right is +1 semitone', () {
      expect(layout.noteAt(1, 0), 37);
    });

    test('one row up is +5 semitones (a perfect fourth)', () {
      expect(layout.noteAt(0, 1), 41);
    });

    test('grid corners span C1..F#4', () {
      expect(layout.noteAt(7, 0), 43); // bottom-right
      expect(layout.noteAt(0, 7), 71); // top-left
      expect(layout.noteAt(7, 7), 78); // top-right
    });

    test('octave shift moves the whole grid by 12', () {
      final up = layout.transposed(12);
      expect(up.noteAt(0, 0), 48);
      expect(up.noteAt(7, 7), 90);
    });

    test('root detection follows the base pitch class', () {
      expect(layout.isRoot(36), isTrue); // C
      expect(layout.isRoot(48), isTrue); // C, an octave up
      expect(layout.isRoot(37), isFalse); // C#
    });
  });
}
