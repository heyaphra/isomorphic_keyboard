import 'package:flutter_test/flutter_test.dart';
import 'package:isomorphic_keyboard/core/iso_layout.dart';
import 'package:isomorphic_keyboard/core/voice_manager.dart';

void main() {
  group('VoiceManager', () {
    late List<List<int>> sent;
    late VoiceManager vm;

    setUp(() {
      sent = [];
      vm = VoiceManager(send: sent.add);
    });

    test('down then up emits note-on (vel 100) then matching note-off', () {
      vm.onPointerDown(1, 0, 0); // base note 36
      vm.onPointerUp(1);
      expect(sent, [
        [0x90, 36, 100],
        [0x80, 36, 0],
      ]);
      expect(vm.activeVoiceCount, 0);
    });

    test('duplicate pointerId on down is ignored', () {
      vm.onPointerDown(1, 0, 0);
      vm.onPointerDown(1, 1, 0); // same pointer id -> ignored
      expect(vm.activeVoiceCount, 1);
      expect(sent, [
        [0x90, 36, 100],
      ]);
    });

    test('out-of-range note sends nothing and is not tracked', () {
      final high = VoiceManager(
        send: sent.add,
        layout: const IsoLayout(base: 200),
      );
      high.onPointerDown(1, 0, 0); // note 200 > 127
      expect(sent, isEmpty);
      expect(high.activeVoiceCount, 0);
    });

    test('panic note-offs all held, then CC120, CC123, recenters bend', () {
      vm.onPointerDown(1, 0, 0); // 36
      vm.onPointerDown(2, 1, 0); // 37
      sent.clear();
      vm.panic();
      expect(sent, [
        [0x80, 36, 0],
        [0x80, 37, 0],
        [0xB0, 120, 0], // all sound off
        [0xB0, 123, 0], // all notes off
        [0xE0, 0, 64], // bend recenter (8192)
      ]);
      expect(vm.activeVoiceCount, 0);
    });

    test('setGlobalBend emits one pitch-bend message', () {
      vm.setGlobalBend(0.0);
      expect(sent, [
        [0xE0, 0, 64],
      ]);
    });
  });
}
