import 'package:flutter/material.dart';

import '../midi/midi_sink.dart';
import '../midi/network_midi_initiator.dart';
import '../ui/bend_strip.dart';
import '../ui/midi_destination_picker.dart';
import '../ui/octave_controls.dart';
import '../ui/pad_grid.dart';
import '../ui/panic_button.dart';
import '../ui/settings_sheet.dart';
import 'app_state.dart';
import 'midi_connection.dart';
import 'pressed_cells.dart';

/// Owns the app state for one playing session and lays out the landscape
/// surface: the bend strip on the left edge, the pad grid filling the rest, and
/// a floating control cluster (octave / panic / MIDI / settings).
class PlaySurface extends StatefulWidget {
  const PlaySurface({super.key, this.autoConnect = true});

  /// Enable the network session and scan for devices on start. Turned off in
  /// widget tests so they never reach the platform channels.
  final bool autoConnect;

  @override
  State<PlaySurface> createState() => _PlaySurfaceState();
}

class _PlaySurfaceState extends State<PlaySurface> with WidgetsBindingObserver {
  final CoreMidiSink _sink = CoreMidiSink();
  final NetworkMidiInitiator _initiator = MethodChannelNetworkMidiInitiator();
  final AppState _state = AppState();
  final PressedCells _pressed = PressedCells();
  late final MidiConnection _conn = MidiConnection(_sink, _initiator);

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _state.attachSink(_sink);
    if (widget.autoConnect) _conn.init();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _sink.disconnect();
    _conn.dispose();
    _state.dispose();
    _pressed.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Kill all sound when the app leaves the foreground, so nothing hangs.
    if (state == AppLifecycleState.paused ||
        state == AppLifecycleState.detached) {
      _panic();
    }
  }

  void _panic() {
    _state.panic();
    _pressed.clear();
  }

  void _openDestinationPicker() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        content: SizedBox(
          width: 420,
          child: MidiDestinationPicker(connection: _conn),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(context).pop(),
            child: const Text('Done'),
          ),
        ],
      ),
    );
  }

  void _openSettings() {
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      showDragHandle: true,
      builder: (context) => SettingsSheet(state: _state, connection: _conn),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF101114),
      body: SafeArea(
        child: Row(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            BendStrip(onBend: _state.setBend),
            Expanded(
              child: Stack(
                children: [
                  Positioned.fill(
                    child: PadGrid(state: _state, pressed: _pressed),
                  ),
                  Positioned(
                    top: 8,
                    right: 8,
                    child: _ControlCluster(
                      state: _state,
                      connection: _conn,
                      onPanic: _panic,
                      onPickDestination: _openDestinationPicker,
                      onOpenSettings: _openSettings,
                    ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Floating top-right controls: octave shift, panic, MIDI status, settings.
class _ControlCluster extends StatelessWidget {
  const _ControlCluster({
    required this.state,
    required this.connection,
    required this.onPanic,
    required this.onPickDestination,
    required this.onOpenSettings,
  });

  final AppState state;
  final MidiConnection connection;
  final VoidCallback onPanic;
  final VoidCallback onPickDestination;
  final VoidCallback onOpenSettings;

  @override
  Widget build(BuildContext context) {
    return Container(
      decoration: BoxDecoration(
        color: const Color(0xCC1A1B1F),
        borderRadius: BorderRadius.circular(14),
      ),
      padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 4),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          OctaveControls(state: state),
          const SizedBox(width: 8),
          PanicButton(onPressed: onPanic),
          const SizedBox(width: 8),
          ListenableBuilder(
            listenable: connection,
            builder: (context, _) {
              final connected = connection.isConnected;
              return IconButton.filledTonal(
                onPressed: onPickDestination,
                icon: Icon(connected ? Icons.wifi : Icons.wifi_off),
                tooltip: connected
                    ? 'MIDI: ${connection.connectionLabel ?? "connected"}'
                    : 'MIDI: not connected',
              );
            },
          ),
          const SizedBox(width: 8),
          IconButton.filledTonal(
            onPressed: onOpenSettings,
            icon: const Icon(Icons.settings),
            tooltip: 'Settings',
          ),
        ],
      ),
    );
  }
}
