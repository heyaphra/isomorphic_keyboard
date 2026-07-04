import 'dart:async';

import 'package:flutter/foundation.dart';

import '../core/midi.dart';
import '../midi/midi_sink.dart';
import '../midi/network_midi_initiator.dart';

/// Controller for discovering and connecting a MIDI destination. It wraps the
/// [MidiTransport] (USB / BLE / network-session enumeration + byte send) and
/// the [NetworkMidiInitiator] (the iPad-initiates-the-RTP-session shim). Both
/// platform surfaces stay behind interfaces, so this never imports the plugin
/// or a platform channel and stays unit-testable with fakes.
///
/// Wireless flow: the initiator dials the chosen Mac and remembers it, so it
/// auto-reconnects on later launches with no clicks. The plugin only routes
/// MIDI to destinations it has itself connected to, so once the network
/// destination (the session endpoint) appears we bind it on the sink — without
/// that, `send` reaches nothing even though the RTP session is up. [netStatus]
/// reflects the live session; wired USB/BLE devices are picked + bound the same
/// way.
class MidiConnection extends ChangeNotifier {
  MidiConnection(this._sink, this._initiator);

  final MidiTransport _sink;
  final NetworkMidiInitiator _initiator;
  StreamSubscription<String>? _setupSub;
  StreamSubscription<List<NetworkHost>>? _hostsSub;
  StreamSubscription<NetworkMidiStatus>? _statusSub;

  List<MidiDestination> _destinations = const [];
  List<NetworkHost> _hosts = const [];
  NetworkMidiStatus _netStatus = NetworkMidiStatus.idle;
  bool _busy = false;
  String? _error;

  /// USB / BLE destinations from the plugin (network entries are handled via
  /// [hosts] instead, so they're filtered out here to avoid duplication).
  List<MidiDestination> get devices =>
      _destinations.where((d) => d.type != 'network').toList();

  /// Macs discovered on the LAN that the iPad can dial.
  List<NetworkHost> get hosts => _hosts;

  /// Live status of the iPad-initiated network session.
  NetworkMidiStatus get netStatus => _netStatus;

  /// A bound USB/BLE destination, if one was explicitly picked.
  MidiDestination? get connected => _sink.connectedDestination;

  /// Whether anything is connected — a bound device or the network session.
  bool get isConnected => _sink.isConnected || _netStatus.isConnected;

  /// Human label for the active connection (bound device or dialed Mac).
  String? get connectionLabel {
    final device = _sink.connectedDestination;
    if (device != null) return device.name;
    if (_netStatus.isConnected) return _netStatus.hostName;
    return null;
  }

  bool get busy => _busy;
  String? get error => _error;

  /// Enable the network session, start discovery + auto-reconnect, do a first
  /// scan, and watch for setup changes. Call once on startup; tolerant of
  /// offline contexts (the streams simply never emit).
  Future<void> init() async {
    _sink.enableNetworkSession();
    _hostsSub = _initiator.discovered.listen((hosts) {
      _hosts = hosts;
      notifyListeners();
    }, onError: (_) {});
    _statusSub = _initiator.status.listen((status) {
      _netStatus = status;
      notifyListeners();
    }, onError: (_) {});
    await _initiator.start();
    await refresh();
    _setupSub = _sink.onSetupChanged?.listen((_) => refresh(), onError: (_) {});
  }

  Future<void> refresh() async {
    _busy = true;
    notifyListeners();
    try {
      _destinations = await _sink.listDestinations();
      await _bindNetworkDestination();
      _error = null;
    } catch (e) {
      _error = '$e';
    } finally {
      _busy = false;
      notifyListeners();
    }
  }

  /// The shim establishes the RTP session, but the plugin sends only to
  /// destinations it has connected to — so bind the Mac's network endpoint when
  /// it appears (unless the user already bound a wired device). Without this,
  /// nothing is actually sent even while [netStatus] reads connected.
  Future<void> _bindNetworkDestination() async {
    if (_sink.isConnected) return;
    for (final d in _destinations) {
      if (d.type == 'network') {
        await _sink.connect(d);
        return;
      }
    }
  }

  /// Dial a discovered Mac; the native side remembers it for auto-reconnect.
  Future<void> connectHost(NetworkHost host) async {
    try {
      await _initiator.connect(host);
      _error = null;
    } catch (e) {
      _error = '$e';
    }
    notifyListeners();
  }

  /// Drop the network session and stop auto-reconnecting to that Mac.
  Future<void> forgetHost() async {
    try {
      await _initiator.forget();
      _error = null;
    } catch (e) {
      _error = '$e';
    }
    notifyListeners();
  }

  /// Bind a USB/BLE destination for targeted sends (wired path).
  Future<void> connect(MidiDestination destination) async {
    try {
      await _sink.connect(destination);
      _error = null;
    } catch (e) {
      _error = '$e';
    }
    notifyListeners();
  }

  void disconnect() {
    _sink.disconnect();
    notifyListeners();
  }

  /// Fire a middle-C note-on/off to confirm notes reach the DAW.
  void sendTestNote() {
    _sink.send(MidiMessages.noteOn(60, 100));
    _sink.send(MidiMessages.noteOff(60));
  }

  @override
  void dispose() {
    _setupSub?.cancel();
    _hostsSub?.cancel();
    _statusSub?.cancel();
    super.dispose();
  }
}
