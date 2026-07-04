import 'package:flutter/services.dart';

/// A host (a Mac) advertising an RTP-MIDI session on the LAN that the iPad can
/// dial. Transport-agnostic, mirroring [MidiDestination]; identified by its
/// Bonjour service [name], which is what the native side matches on to
/// auto-reconnect.
class NetworkHost {
  const NetworkHost({required this.name});

  final String name;

  @override
  bool operator ==(Object other) => other is NetworkHost && other.name == name;

  @override
  int get hashCode => name.hashCode;
}

/// Phase of the outbound RTP-MIDI session the iPad initiates.
enum NetworkPhase { idle, connecting, connected }

/// Connection status: the [phase] plus the [hostName] it applies to (the Mac
/// being dialed or connected), or null when idle.
class NetworkMidiStatus {
  const NetworkMidiStatus(this.phase, [this.hostName]);

  final NetworkPhase phase;
  final String? hostName;

  static const idle = NetworkMidiStatus(NetworkPhase.idle);

  bool get isConnected => phase == NetworkPhase.connected;
}

/// Initiates the outbound RTP-MIDI session that `flutter_midi_command` cannot:
/// the iPad dials a discovered Mac, and the native side remembers it so later
/// launches auto-reconnect with no clicks. CoreMIDI's `MIDINetworkSession`
/// lives behind this seam (in `ios/Runner/MidiNetworkInitiator.swift`); tests
/// fake the interface, exactly like [MidiSink].
abstract interface class NetworkMidiInitiator {
  /// Macs currently discovered on the LAN (Bonjour `_apple-midi._udp`).
  Stream<List<NetworkHost>> get discovered;

  /// Outbound connection status (idle / connecting / connected + which host).
  Stream<NetworkMidiStatus> get status;

  /// Start discovery and auto-reconnect to the remembered host, if any.
  Future<void> start();

  /// Dial [host] and remember it as the auto-reconnect target.
  Future<void> connect(NetworkHost host);

  /// Drop the session and forget the remembered host (stops auto-reconnect).
  Future<void> forget();
}

/// Platform-channel client over the native shim. Confines the channels to this
/// file, exactly as `CoreMidiSink` confines the plugin. iOS-only; on other
/// platforms the channels are absent, so calls degrade to no-ops and the event
/// streams simply never emit.
class MethodChannelNetworkMidiInitiator implements NetworkMidiInitiator {
  static const _methods = MethodChannel('isomorphic_keyboard/midi_network');
  static const _discoveredEvents =
      EventChannel('isomorphic_keyboard/midi_network/discovered');
  static const _statusEvents =
      EventChannel('isomorphic_keyboard/midi_network/status');

  late final Stream<List<NetworkHost>> _discovered =
      _discoveredEvents.receiveBroadcastStream().map(_decodeHosts);

  late final Stream<NetworkMidiStatus> _status =
      _statusEvents.receiveBroadcastStream().map(_decodeStatus);

  @override
  Stream<List<NetworkHost>> get discovered => _discovered;

  @override
  Stream<NetworkMidiStatus> get status => _status;

  @override
  Future<void> start() => _invoke('start');

  @override
  Future<void> connect(NetworkHost host) => _invoke('connect', host.name);

  @override
  Future<void> forget() => _invoke('forget');

  Future<void> _invoke(String method, [Object? arg]) async {
    try {
      await _methods.invokeMethod<void>(method, arg);
    } on MissingPluginException {
      // Not iOS (or the channel is unregistered) — nothing to initiate.
    }
  }

  static List<NetworkHost> _decodeHosts(dynamic event) {
    final names = (event as List).cast<String>();
    return [for (final name in names) NetworkHost(name: name)];
  }

  static NetworkMidiStatus _decodeStatus(dynamic event) {
    final map = (event as Map).cast<String, dynamic>();
    final phase = switch (map['phase'] as String?) {
      'connecting' => NetworkPhase.connecting,
      'connected' => NetworkPhase.connected,
      _ => NetworkPhase.idle,
    };
    return NetworkMidiStatus(phase, map['host'] as String?);
  }
}
