import 'package:flutter/material.dart';

import '../app/pressed_cells.dart';
import '../core/iso_layout.dart';
import '../core/pitch_names.dart';

/// Colors for the pad grid — a dark instrument palette.
class GridPalette {
  const GridPalette({
    this.pad = const Color(0xFF2A2D34),
    this.root = const Color(0xFF35507A),
    this.pressed = const Color(0xFF4E9BFF),
    this.disabled = const Color(0xFF17181B),
    this.label = const Color(0xFFC2C6CE),
  });

  final Color pad;
  final Color root;
  final Color pressed;
  final Color disabled;
  final Color label;
}

/// Paints the 8x8 isomorphic pad grid. **Row 0 is the BOTTOM row.**
///
/// Settings changes (layout / toggles) arrive by rebuilding this painter via a
/// [ListenableBuilder] on AppState; the press hot path repaints cheaply through
/// the [PressedCells] passed as `repaint:` — no widget rebuild per touch. Note
/// labels are laid out once at construction (off the hot path) and cached.
class GridPainter extends CustomPainter {
  GridPainter({
    required this.layout,
    required this.pressed,
    required this.rootHighlight,
    required this.showLabels,
    required Listenable repaint,
    this.palette = const GridPalette(),
    this.gap = 6.0,
    this.cornerRadius = 8.0,
  }) : super(repaint: repaint) {
    if (showLabels) _buildLabels();
  }

  final IsoLayout layout;
  final PressedCells pressed;
  final bool rootHighlight;
  final bool showLabels;
  final GridPalette palette;
  final double gap;
  final double cornerRadius;

  final Map<int, TextPainter> _labels = {};

  void _buildLabels() {
    final style = TextStyle(
      color: palette.label,
      fontSize: 13,
      fontWeight: FontWeight.w500,
    );
    for (var row = 0; row < layout.rows; row++) {
      for (var col = 0; col < layout.cols; col++) {
        final note = layout.noteAt(col, row);
        if (note < 0 || note > 127) continue;
        _labels.putIfAbsent(
          note,
          () => TextPainter(
            text: TextSpan(text: noteNameWithOctave(note), style: style),
            textDirection: TextDirection.ltr,
          )..layout(),
        );
      }
    }
  }

  @override
  void paint(Canvas canvas, Size size) {
    final cols = layout.cols;
    final rows = layout.rows;
    final cellW = size.width / cols;
    final cellH = size.height / rows;
    final paint = Paint();

    for (var row = 0; row < rows; row++) {
      for (var col = 0; col < cols; col++) {
        final note = layout.noteAt(col, row);
        final inRange = note >= 0 && note <= 127;
        final left = col * cellW;
        final top = (rows - 1 - row) * cellH; // row 0 at the bottom
        final rect = Rect.fromLTWH(
          left + gap / 2,
          top + gap / 2,
          cellW - gap,
          cellH - gap,
        );
        final rrect = RRect.fromRectAndRadius(
          rect,
          Radius.circular(cornerRadius),
        );

        final cellId = row * cols + col;
        final Color fill;
        if (!inRange) {
          fill = palette.disabled;
        } else if (pressed.contains(cellId)) {
          fill = palette.pressed;
        } else if (rootHighlight && layout.isRoot(note)) {
          fill = palette.root;
        } else {
          fill = palette.pad;
        }
        canvas.drawRRect(rrect, paint..color = fill);

        if (showLabels && inRange) {
          final tp = _labels[note];
          if (tp != null) {
            tp.paint(
              canvas,
              Offset(
                rect.center.dx - tp.width / 2,
                rect.center.dy - tp.height / 2,
              ),
            );
          }
        }
      }
    }
  }

  @override
  bool shouldRepaint(GridPainter old) =>
      rootHighlight != old.rootHighlight ||
      showLabels != old.showLabels ||
      layout.base != old.layout.base ||
      layout.cols != old.layout.cols ||
      layout.rows != old.layout.rows ||
      layout.dCol != old.layout.dCol ||
      layout.dRow != old.layout.dRow;
}
