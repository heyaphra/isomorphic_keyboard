import 'dart:typed_data';

import 'package:flutter_midi_command/flutter_midi_command.dart';

/// The single IO seam. The pure core emits MIDI byte lists; an implementation
/// of this interface puts them on the wire. Swapping transports never touches
/// the core (layout / voice manager / encoder).
abstract interface class MidiSink {
  void send(List<int> bytes);
}

/// Transport-agnostic description of a MIDI destination, so nothing outside
/// this file needs the plugin's own types. (Keeps the plugin import confined to
/// the IO seam — a different transport could expose the same shape.)
class MidiDestination {
  const MidiDestination({
    required this.id,
    required this.name,
    required this.type,
  });

  final String id;
  final String name;
  final String type;
}

/// The discovery + connection surface the connection controller needs, lifted
/// behind an interface so that controller stays headless-testable (a fake
/// stands in under `flutter test`). [CoreMidiSink] is the production
/// implementation; it also satisfies [MidiSink] for the hot-path send.
abstract interface class MidiTransport implements MidiSink {
  void enableNetworkSession();
  Future<List<MidiDestination>> listDestinations();
  Stream<String>? get onSetupChanged;
  Future<void> connect(MidiDestination destination);
  void disconnect();
  MidiDestination? get connectedDestination;
  bool get isConnected;
}

/// CoreMIDI transport over `flutter_midi_command`. Targets the Mac's Network
/// MIDI session (RTP-MIDI over UDP), bridge-free.
///
/// Setup: iPad + Mac on the same LAN; enable a Network MIDI session in the
/// Mac's Audio MIDI Setup and select it as a MIDI input in the DAW (see
/// docs/MAC_MIDI_SETUP.md). iOS prompts for local-network permission on first
/// use (NSLocalNetworkUsageDescription).
class CoreMidiSink implements MidiTransport {
  final MidiCommand _midi = MidiCommand();
  final Map<String, MidiDevice> _known = {};
  MidiDevice? _device;

  @override
  MidiDestination? get connectedDestination =>
      _device == null ? null : _toDestination(_device!);
  @override
  bool get isConnected => _device != null;

  /// Hot path: convert to bytes and ship synchronously. With no device bound
  /// this is a harmless no-op, so the grid stays playable offline.
  @override
  void send(List<int> bytes) {
    _midi.sendData(Uint8List.fromList(bytes), deviceId: _device?.id);
  }

  /// Enable the iOS CoreMIDI network session so the Mac's session shows up as a
  /// destination. iOS-only; a no-op elsewhere.
  @override
  void enableNetworkSession() => _midi.setNetworkSessionEnabled(true);

  /// All MIDI destinations currently visible (USB / BLE / network session).
  @override
  Future<List<MidiDestination>> listDestinations() async {
    final devices = await _midi.devices ?? const [];
    _known
      ..clear()
      ..addEntries(devices.map((d) => MapEntry(d.id, d)));
    return devices.map(_toDestination).toList();
  }

  /// Fires when the MIDI setup changes (a device appears / disappears).
  @override
  Stream<String>? get onSetupChanged => _midi.onMidiSetupChanged;

  @override
  Future<void> connect(MidiDestination destination) async {
    final device = _known[destination.id];
    if (device == null) return;
    final current = _device;
    if (current != null && current.id != device.id) {
      _midi.disconnectDevice(current);
    }
    await _midi.connectToDevice(device);
    _device = device;
  }

  @override
  void disconnect() {
    final d = _device;
    if (d != null) _midi.disconnectDevice(d);
    _device = null;
  }

  MidiDestination _toDestination(MidiDevice d) =>
      MidiDestination(id: d.id, name: d.name, type: d.type);
}
