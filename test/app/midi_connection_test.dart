import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/midi_connection.dart';
import 'package:isomorphic_keyboard/midi/midi_sink.dart';
import 'package:isomorphic_keyboard/midi/network_midi_initiator.dart';

/// Stands in for [CoreMidiSink] so the controller runs headless — no plugin,
/// no platform channels. Same spirit as `_CaptureSink` in app_state_test.dart.
class _FakeTransport implements MidiTransport {
  List<MidiDestination> destinations = const [];
  bool networkEnabled = false;
  MidiDestination? _bound;
  final List<List<int>> sent = [];

  @override
  void enableNetworkSession() => networkEnabled = true;
  @override
  Future<List<MidiDestination>> listDestinations() async => destinations;
  @override
  Stream<String>? get onSetupChanged => null;
  @override
  Future<void> connect(MidiDestination destination) async => _bound = destination;
  @override
  void disconnect() => _bound = null;
  @override
  MidiDestination? get connectedDestination => _bound;
  @override
  bool get isConnected => _bound != null;
  @override
  void send(List<int> bytes) => sent.add(bytes);
}

class _FakeInitiator implements NetworkMidiInitiator {
  final discoveredCtrl = StreamController<List<NetworkHost>>.broadcast();
  final statusCtrl = StreamController<NetworkMidiStatus>.broadcast();
  bool started = false;
  final List<String> dialed = [];
  int forgetCount = 0;

  @override
  Stream<List<NetworkHost>> get discovered => discoveredCtrl.stream;
  @override
  Stream<NetworkMidiStatus> get status => statusCtrl.stream;
  @override
  Future<void> start() async => started = true;
  @override
  Future<void> connect(NetworkHost host) async => dialed.add(host.name);
  @override
  Future<void> forget() async => forgetCount++;
}

void main() {
  late _FakeTransport transport;
  late _FakeInitiator initiator;
  late MidiConnection conn;

  setUp(() {
    transport = _FakeTransport();
    initiator = _FakeInitiator();
    conn = MidiConnection(transport, initiator);
  });

  tearDown(() => conn.dispose());

  test('init enables the network session and starts the initiator', () async {
    await conn.init();
    expect(transport.networkEnabled, isTrue);
    expect(initiator.started, isTrue);
  });

  test('discovered Macs surface as hosts', () async {
    await conn.init();
    initiator.discoveredCtrl.add([const NetworkHost(name: 'Studio Mac')]);
    await pumpEventQueue();
    expect(conn.hosts.map((h) => h.name), ['Studio Mac']);
  });

  test('connecting a host dials it through the initiator (which remembers it)',
      () async {
    await conn.init();
    await conn.connectHost(const NetworkHost(name: 'Studio Mac'));
    expect(initiator.dialed, ['Studio Mac']);
  });

  test('network status drives isConnected + connectionLabel', () async {
    await conn.init();
    expect(conn.isConnected, isFalse);

    initiator.statusCtrl
        .add(const NetworkMidiStatus(NetworkPhase.connected, 'Studio Mac'));
    await pumpEventQueue();

    expect(conn.isConnected, isTrue);
    expect(conn.connectionLabel, 'Studio Mac');
  });

  test('forget tells the initiator to drop + stop auto-reconnecting', () async {
    await conn.init();
    await conn.forgetHost();
    expect(initiator.forgetCount, 1);
  });

  test('binds the network destination so the plugin routes MIDI to the Mac',
      () async {
    transport.destinations = const [
      MidiDestination(id: 'n', name: 'Session 1', type: 'network'),
    ];
    await conn.init();
    // The plugin only sends to a connected destination; the network endpoint
    // must be bound or `send` reaches nothing.
    expect(transport.connectedDestination?.id, 'n');
  });

  test('network destinations are hidden from the wired device list', () async {
    transport.destinations = const [
      MidiDestination(id: 'n', name: 'Session 1', type: 'network'),
      MidiDestination(id: 'u', name: 'USB MIDI', type: 'native'),
    ];
    await conn.init();
    // Macs are handled via [hosts]; only non-network devices show here.
    expect(conn.devices.map((d) => d.name), ['USB MIDI']);
  });
}
