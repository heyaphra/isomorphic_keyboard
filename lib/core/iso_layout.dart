/// Pure model of the isomorphic playing surface.
///
/// The layout is an affine map from grid coordinates to MIDI note numbers:
///
///     note(col, row) = base + col * dCol + row * dRow
///
/// For the only layout in v1 — Ableton Push 8x8, fourths, chromatic —
/// dCol = 1 (one semitone per column, moving right) and
/// dRow = 5 (a perfect fourth per row, moving up).
///
/// No Flutter or IO imports: this stays headless-testable.
class IsoLayout {
  const IsoLayout({
    this.base = 36, // C1 in Ableton's C3 = middle-C naming.
    this.dCol = 1,
    this.dRow = 5,
    this.cols = 8,
    this.rows = 8,
  });

  /// MIDI note at the bottom-left pad (col 0, row 0).
  final int base;

  /// Semitone step per column (moving right).
  final int dCol;

  /// Semitone step per row (moving up).
  final int dRow;

  final int cols;
  final int rows;

  /// MIDI note number for a pad. Columns left->right (0..cols-1),
  /// rows bottom->top (0..rows-1). May fall outside 0..127 at extreme
  /// octave shifts; callers should guard before sending.
  int noteAt(int col, int row) => base + col * dCol + row * dRow;

  /// A copy shifted by [semitones]. Use +/-12 for octave buttons.
  IsoLayout transposed(int semitones) => IsoLayout(
    base: base + semitones,
    dCol: dCol,
    dRow: dRow,
    cols: cols,
    rows: rows,
  );

  /// True if [note] shares the base's pitch class (i.e. it's a root pad).
  /// Use this to drive root highlighting in the grid.
  bool isRoot(int note) => (note % 12) == (base % 12);
}
