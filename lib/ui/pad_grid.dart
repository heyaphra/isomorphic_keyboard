import 'package:flutter/material.dart';

import '../app/app_state.dart';
import '../app/pressed_cells.dart';
import 'grid_painter.dart';

/// Hosts the [GridPainter] and a single raw [Listener] for pointer input.
///
/// Each pointer is tracked by its `event.pointer` id. A pad **captures** the
/// touch on down (note-on); movement afterwards is ignored (no glissando), and
/// up/cancel ends the note. This is intentionally not a `GestureDetector`.
class PadGrid extends StatelessWidget {
  const PadGrid({super.key, required this.state, required this.pressed});

  final AppState state;
  final PressedCells pressed;

  void _handleDown(PointerDownEvent e, Size size) {
    if (!size.width.isFinite || !size.height.isFinite) return;
    final layout = state.layout;
    final cellW = size.width / layout.cols;
    final cellH = size.height / layout.rows;
    final col = (e.localPosition.dx / cellW).floor().clamp(0, layout.cols - 1);
    final rowFromTop = (e.localPosition.dy / cellH).floor().clamp(
      0,
      layout.rows - 1,
    );
    final row = (layout.rows - 1) - rowFromTop; // row 0 is the bottom
    final note = layout.noteAt(col, row);
    if (note < 0 || note > 127) return; // mirror VoiceManager's range guard
    state.noteDown(e.pointer, col, row);
    pressed.press(e.pointer, row * layout.cols + col);
  }

  void _handleUp(PointerEvent e) {
    state.noteUp(e.pointer);
    pressed.release(e.pointer);
  }

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final size = constraints.biggest;
        return Listener(
          behavior: HitTestBehavior.opaque,
          onPointerDown: (e) => _handleDown(e, size),
          onPointerUp: _handleUp,
          onPointerCancel: _handleUp,
          child: ListenableBuilder(
            listenable: state,
            builder: (context, _) => CustomPaint(
              size: Size.infinite,
              painter: GridPainter(
                layout: state.layout,
                pressed: pressed,
                rootHighlight: state.rootHighlight,
                showLabels: state.showLabels,
                repaint: pressed,
              ),
            ),
          ),
        );
      },
    );
  }
}
