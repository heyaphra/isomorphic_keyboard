import 'iso_layout.dart';
import 'midi.dart';

/// One sounding note, bound to the touch pointer that started it.
///
/// The bendX / timbreY / pressureZ fields are intentionally inert in v1.
/// They exist so per-note MPE could be added later without reshaping the
/// model — but nothing populates or routes them now. Do not wire them up.
class Voice {
  Voice({required this.note, required this.channel});
  final int note;
  final int channel;

  // Inert — reserved for a possible future MPE phase. Leave untouched.
  double bendX = 0.0;
  double timbreY = 0.0;
  double pressureZ = 0.0;
}

/// Owns note on/off, the active-note set (for panic), and the single
/// channel-wide pitch bend. Pure: emits MIDI byte lists through [send];
/// no Flutter or IO imports. Unit-testable by capturing [send] calls.
class VoiceManager {
  VoiceManager({
    required this.send,
    this.layout = const IsoLayout(),
    this.channel = 0,
    this.velocity = 100,
  });

  /// Sink for raw MIDI messages. Wire this to a MidiSink in the app layer.
  final void Function(List<int> bytes) send;

  IsoLayout layout;
  final int channel;

  /// Fixed global velocity for every note-on (v1 has no velocity sensing).
  int velocity;

  final Map<int, Voice> _byPointer = {};

  /// Press: bind the touch to the pad it landed on and sound the note.
  /// Movement after this is ignored for note logic (pads capture the touch).
  void onPointerDown(int pointerId, int col, int row) {
    if (_byPointer.containsKey(pointerId)) return;
    final note = layout.noteAt(col, row);
    if (note < 0 || note > 127) return;
    _byPointer[pointerId] = Voice(note: note, channel: channel);
    send(MidiMessages.noteOn(note, velocity, channel: channel));
  }

  /// Release: stop the note bound to this touch.
  void onPointerUp(int pointerId) {
    final voice = _byPointer.remove(pointerId);
    if (voice == null) return;
    send(MidiMessages.noteOff(voice.note, channel: channel));
  }

  /// Channel-wide pitch bend from the global strip. [normalized] in -1..1,
  /// 0.0 = no bend. Call with 0.0 on release for spring-back.
  void setGlobalBend(double normalized) {
    send(
      MidiMessages.pitchBend(
        MidiMessages.bendValueFromNormalized(normalized),
        channel: channel,
      ),
    );
  }

  /// All-notes-off safety net. Note-offs every active note, then sends
  /// all-sound-off / all-notes-off and recenters the bend.
  void panic() {
    for (final voice in _byPointer.values) {
      send(MidiMessages.noteOff(voice.note, channel: channel));
    }
    _byPointer.clear();
    send(
      MidiMessages.controlChange(
        MidiMessages.ccAllSoundOff,
        0,
        channel: channel,
      ),
    );
    send(
      MidiMessages.controlChange(
        MidiMessages.ccAllNotesOff,
        0,
        channel: channel,
      ),
    );
    send(MidiMessages.pitchBend(8192, channel: channel));
  }

  int get activeVoiceCount => _byPointer.length;
}
