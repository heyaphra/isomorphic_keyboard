/// Pure note-name helpers. No Flutter / IO — stays headless-testable.
///
/// Octave numbering follows the Ableton / Yamaha "C3 = middle C" convention
/// used throughout this app, so MIDI note 60 is "C3" and the layout's default
/// base 36 is "C1". (Scientific pitch notation would instead call 60 "C4".)
library;

const List<String> _sharpNames = [
  'C',
  'C#',
  'D',
  'D#',
  'E',
  'F',
  'F#',
  'G',
  'G#',
  'A',
  'A#',
  'B',
];

const List<String> _flatNames = [
  'C',
  'Db',
  'D',
  'Eb',
  'E',
  'F',
  'Gb',
  'G',
  'Ab',
  'A',
  'Bb',
  'B',
];

/// Pitch-class name for [note] (octave-agnostic). E.g. 60 -> "C", 61 -> "C#".
String pitchClassName(int note, {bool sharps = true}) =>
    (sharps ? _sharpNames : _flatNames)[note % 12];

/// Octave number for [note] under the C3 = middle C convention. 60 -> 3.
int octaveOf(int note) => (note ~/ 12) - 2;

/// Full name with octave, e.g. 36 -> "C1", 60 -> "C3".
String noteNameWithOctave(int note, {bool sharps = true}) =>
    '${pitchClassName(note, sharps: sharps)}${octaveOf(note)}';
