import 'package:flutter/material.dart';

import '../app/app_state.dart';

/// Octave −/+ shift for the whole grid, with the current shift shown between.
class OctaveControls extends StatelessWidget {
  const OctaveControls({super.key, required this.state});

  final AppState state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final shift = state.octaveShift;
        return Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton.filledTonal(
              onPressed: () => state.shiftOctave(-1),
              icon: const Icon(Icons.remove),
              tooltip: 'Octave down',
            ),
            SizedBox(
              width: 56,
              child: Text(
                'Oct ${shift >= 0 ? '+' : ''}$shift',
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            IconButton.filledTonal(
              onPressed: () => state.shiftOctave(1),
              icon: const Icon(Icons.add),
              tooltip: 'Octave up',
            ),
          ],
        );
      },
    );
  }
}
