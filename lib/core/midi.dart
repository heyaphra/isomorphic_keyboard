/// Pure MIDI byte construction. No IO; returns raw message byte lists.
///
/// Channel is 0-indexed on the wire: MIDI channel 1 == [channel] 0.
/// v1 uses a single channel throughout.
class MidiMessages {
  MidiMessages._();

  static List<int> noteOn(int note, int velocity, {int channel = 0}) => [
    0x90 | (channel & 0x0F),
    note & 0x7F,
    velocity & 0x7F,
  ];

  static List<int> noteOff(int note, {int channel = 0}) => [
    0x80 | (channel & 0x0F),
    note & 0x7F,
    0x00,
  ];

  static List<int> controlChange(
    int controller,
    int value, {
    int channel = 0,
  }) => [0xB0 | (channel & 0x0F), controller & 0x7F, value & 0x7F];

  /// 14-bit pitch bend. [value] in 0..16383, center 8192 (no bend).
  static List<int> pitchBend(int value, {int channel = 0}) {
    final v = value.clamp(0, 16383);
    return [0xE0 | (channel & 0x0F), v & 0x7F, (v >> 7) & 0x7F];
  }

  /// Maps a normalized bend in -1.0..1.0 to the 14-bit pitch-bend range.
  /// 0.0 -> 8192 (center / no bend).
  static int bendValueFromNormalized(double normalized) {
    final n = normalized.clamp(-1.0, 1.0);
    return (8192 + (n * 8191)).round().clamp(0, 16383);
  }

  static const int ccAllSoundOff = 120;
  static const int ccAllNotesOff = 123;

  /// Optional: set pitch-bend sensitivity on the synth via RPN 0 so the
  /// device's range matches [semitones]. Send once on connect.
  static List<List<int>> setBendRangeRpn(int semitones, {int channel = 0}) => [
    controlChange(101, 0, channel: channel), // RPN MSB
    controlChange(
      100,
      0,
      channel: channel,
    ), // RPN LSB -> pitch bend sensitivity
    controlChange(
      6,
      semitones & 0x7F,
      channel: channel,
    ), // data entry MSB (semitones)
    controlChange(38, 0, channel: channel), // data entry LSB (cents)
    controlChange(101, 127, channel: channel), // RPN null (deselect)
    controlChange(100, 127, channel: channel),
  ];
}
