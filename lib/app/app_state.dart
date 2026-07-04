import 'package:flutter/foundation.dart';

import '../core/iso_layout.dart';
import '../core/midi.dart';
import '../core/voice_manager.dart';
import '../midi/midi_sink.dart';

/// App-layer controller: holds the settings surface and wires user intent to
/// the pure [VoiceManager]. No MIDI bytes are built here — that stays in the
/// core. The transport [MidiSink] is attached once it is ready (see step 4);
/// until then sends are dropped, so the grid is playable offline for testing.
class AppState extends ChangeNotifier {
  AppState();

  // --- transport seam ---
  MidiSink? _sink;

  /// Wire up the real MIDI transport. Before this, [_send] is a no-op.
  void attachSink(MidiSink sink) => _sink = sink;
  void _send(List<int> bytes) => _sink?.send(bytes);

  /// The authoritative layout + velocity live on the core voice manager.
  late final VoiceManager _voices = VoiceManager(send: _send);

  // --- settings the core does not own ---
  int _baseNote = 36; // C1, the bottom-left pad
  int _octaveShift = 0; // octaves added on top of the base note
  int _bendRangeSemitones = 2;
  bool _rootHighlight = true;
  bool _showLabels = false;

  // --- read API for widgets / painter ---
  IsoLayout get layout => _voices.layout;
  int get baseNote => _baseNote;
  int get octaveShift => _octaveShift;
  int get velocity => _voices.velocity;
  int get bendRangeSemitones => _bendRangeSemitones;
  bool get rootHighlight => _rootHighlight;
  bool get showLabels => _showLabels;
  int get activeVoiceCount => _voices.activeVoiceCount;

  // --- play intents (delegate straight to the pure core) ---
  void noteDown(int pointerId, int col, int row) =>
      _voices.onPointerDown(pointerId, col, row);
  void noteUp(int pointerId) => _voices.onPointerUp(pointerId);
  void setBend(double normalized) => _voices.setGlobalBend(normalized);
  void panic() => _voices.panic();

  // --- settings intents ---
  void _applyLayout() {
    _voices.layout = IsoLayout(base: _baseNote + 12 * _octaveShift);
    notifyListeners();
  }

  void setBaseNote(int note) {
    _baseNote = note;
    _applyLayout();
  }

  void shiftOctave(int deltaOctaves) {
    _octaveShift += deltaOctaves;
    _applyLayout();
  }

  void setVelocity(int v) {
    _voices.velocity = v.clamp(1, 127);
    notifyListeners();
  }

  void setBendRange(int semitones) {
    _bendRangeSemitones = semitones;
    // Keep the synth's pitch-bend sensitivity in sync if we're connected.
    for (final msg in MidiMessages.setBendRangeRpn(semitones)) {
      _send(msg);
    }
    notifyListeners();
  }

  void setRootHighlight(bool on) {
    _rootHighlight = on;
    notifyListeners();
  }

  void setShowLabels(bool on) {
    _showLabels = on;
    notifyListeners();
  }
}
