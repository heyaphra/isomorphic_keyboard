import 'package:flutter/foundation.dart';

/// Which grid cells are currently lit, for the press hot path. Keyed by a
/// packed cell id (`row * cols + col`). Kept separate from [AppState] so a key
/// press repaints only the grid, never the settings UI.
class PressedCells extends ChangeNotifier {
  final Set<int> _cells = {};
  final Map<int, int> _pointerToCell = {};

  bool contains(int cellId) => _cells.contains(cellId);
  int get count => _cells.length;

  void press(int pointerId, int cellId) {
    _pointerToCell[pointerId] = cellId;
    _cells.add(cellId);
    notifyListeners();
  }

  void release(int pointerId) {
    final cellId = _pointerToCell.remove(pointerId);
    if (cellId == null) return;
    // Only un-light if no other pointer is still holding the same cell.
    if (!_pointerToCell.containsValue(cellId)) _cells.remove(cellId);
    notifyListeners();
  }

  void clear() {
    if (_cells.isEmpty && _pointerToCell.isEmpty) return;
    _pointerToCell.clear();
    _cells.clear();
    notifyListeners();
  }
}
