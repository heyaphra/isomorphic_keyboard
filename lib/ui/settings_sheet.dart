import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/midi_connection.dart';
import '../core/pitch_names.dart';
import 'midi_destination_picker.dart';

/// The entire configuration surface (modal bottom sheet): base note, octave
/// shift, velocity, bend range, MIDI destination, and the two display toggles.
/// Everything is driven through [AppState] intent methods.
class SettingsSheet extends StatefulWidget {
  const SettingsSheet({
    super.key,
    required this.state,
    required this.connection,
  });

  final AppState state;
  final MidiConnection connection;

  @override
  State<SettingsSheet> createState() => _SettingsSheetState();
}

class _SettingsSheetState extends State<SettingsSheet> {
  // Live preview while dragging bend range, so we commit (and emit RPN) once.
  int? _bendPreview;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 20),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Text('Settings', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 12),
                  _slider(
                    label: 'Base note',
                    value:
                        '${noteNameWithOctave(state.baseNote)} (${state.baseNote})',
                    sliderValue: state.baseNote.toDouble(),
                    min: 12,
                    max: 84,
                    divisions: 72,
                    onChanged: (v) => state.setBaseNote(v.round()),
                  ),
                  Row(
                    children: [
                      const Text('Octave shift'),
                      const Spacer(),
                      IconButton(
                        onPressed: () => state.shiftOctave(-1),
                        icon: const Icon(Icons.remove),
                      ),
                      Text(
                        '${state.octaveShift >= 0 ? '+' : ''}'
                        '${state.octaveShift}',
                      ),
                      IconButton(
                        onPressed: () => state.shiftOctave(1),
                        icon: const Icon(Icons.add),
                      ),
                    ],
                  ),
                  _slider(
                    label: 'Velocity',
                    value: '${state.velocity}',
                    sliderValue: state.velocity.toDouble(),
                    min: 1,
                    max: 127,
                    divisions: 126,
                    onChanged: (v) => state.setVelocity(v.round()),
                  ),
                  _slider(
                    label: 'Bend range',
                    value: '±${_bendPreview ?? state.bendRangeSemitones} st',
                    sliderValue: (_bendPreview ?? state.bendRangeSemitones)
                        .toDouble(),
                    min: 1,
                    max: 12,
                    divisions: 11,
                    onChanged: (v) => setState(() => _bendPreview = v.round()),
                    onChangeEnd: (v) {
                      state.setBendRange(v.round());
                      setState(() => _bendPreview = null);
                    },
                  ),
                  const Divider(height: 24),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Highlight root pads'),
                    value: state.rootHighlight,
                    onChanged: state.setRootHighlight,
                  ),
                  SwitchListTile(
                    contentPadding: EdgeInsets.zero,
                    title: const Text('Show note labels'),
                    value: state.showLabels,
                    onChanged: state.setShowLabels,
                  ),
                  const Divider(height: 24),
                  MidiDestinationPicker(connection: widget.connection),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _slider({
    required String label,
    required String value,
    required double sliderValue,
    required double min,
    required double max,
    required int divisions,
    required ValueChanged<double> onChanged,
    ValueChanged<double>? onChangeEnd,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Row(children: [Text(label), const Spacer(), Text(value)]),
        Slider(
          value: sliderValue.clamp(min, max),
          min: min,
          max: max,
          divisions: divisions,
          onChanged: onChanged,
          onChangeEnd: onChangeEnd,
        ),
      ],
    );
  }
}
