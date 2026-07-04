import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/app/pressed_cells.dart';

void main() {
  test('press lights a cell, release clears it', () {
    final p = PressedCells();
    p.press(1, 5);
    expect(p.contains(5), isTrue);
    expect(p.count, 1);
    p.release(1);
    expect(p.contains(5), isFalse);
    expect(p.count, 0);
  });

  test('clear removes everything', () {
    final p = PressedCells();
    p.press(1, 5);
    p.press(2, 6);
    p.clear();
    expect(p.count, 0);
    expect(p.contains(5), isFalse);
  });

  test('a cell held by two pointers stays lit until both release', () {
    final p = PressedCells();
    p.press(1, 5);
    p.press(2, 5); // same cell
    expect(p.count, 1);
    p.release(1);
    expect(p.contains(5), isTrue); // still held by pointer 2
    p.release(2);
    expect(p.contains(5), isFalse);
  });
}
