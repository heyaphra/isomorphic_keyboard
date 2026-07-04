import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';

import '../core/midi.dart';

/// Vertical pitch-bend ribbon on the left edge (mirrors a Push touch strip).
///
/// Absolute Y maps to a normalized bend (top = +1, center = 0, bottom = −1);
/// the value is reported continuously on down and move. On release it springs
/// back to center. Duplicate 14-bit values are coalesced so the wire isn't
/// spammed (the pure [VoiceManager] does not dedup).
class BendStrip extends StatefulWidget {
  const BendStrip({super.key, required this.onBend, this.width = 72});

  final void Function(double normalized) onBend;
  final double width;

  @override
  State<BendStrip> createState() => _BendStripState();
}

class _BendStripState extends State<BendStrip>
    with SingleTickerProviderStateMixin {
  late final AnimationController _spring;
  final ValueNotifier<double> _value = ValueNotifier<double>(0.0);
  int _lastSent14 = 8192; // center
  double _springFrom = 0.0;

  @override
  void initState() {
    super.initState();
    _spring = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 160),
    )..addListener(_onSpringTick);
  }

  void _emit(double normalized) {
    _value.value = normalized; // drives the thumb every frame
    final v14 = MidiMessages.bendValueFromNormalized(normalized);
    if (v14 == _lastSent14) return; // coalesce duplicates
    _lastSent14 = v14;
    widget.onBend(normalized);
  }

  double _normFromY(double y, double height) =>
      (1.0 - 2.0 * (y / height)).clamp(-1.0, 1.0);

  void _onSpringTick() {
    final t = Curves.easeOut.transform(_spring.value);
    _emit(_springFrom * (1.0 - t));
  }

  void _springBack() {
    if (_value.value == 0.0) {
      _emit(0.0);
      return;
    }
    _springFrom = _value.value;
    _spring
      ..reset()
      ..forward();
  }

  @override
  void dispose() {
    _spring.dispose();
    _value.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: widget.width,
      child: LayoutBuilder(
        builder: (context, constraints) {
          final h = constraints.maxHeight;
          return Listener(
            behavior: HitTestBehavior.opaque,
            onPointerDown: (e) {
              _spring.stop();
              _emit(_normFromY(e.localPosition.dy, h));
            },
            onPointerMove: (e) => _emit(_normFromY(e.localPosition.dy, h)),
            onPointerUp: (_) => _springBack(),
            onPointerCancel: (_) => _springBack(),
            child: CustomPaint(
              size: Size.infinite,
              painter: _BendStripPainter(_value),
            ),
          );
        },
      ),
    );
  }
}

class _BendStripPainter extends CustomPainter {
  _BendStripPainter(this.value) : super(repaint: value);

  final ValueListenable<double> value;

  @override
  void paint(Canvas canvas, Size size) {
    canvas.drawRect(
      Offset.zero & size,
      Paint()..color = const Color(0xFF1A1B1F),
    );

    final centerY = size.height / 2;
    canvas.drawLine(
      Offset(0, centerY),
      Offset(size.width, centerY),
      Paint()
        ..color = const Color(0xFF3A3D44)
        ..strokeWidth = 1,
    );

    final n = value.value;
    final y = centerY * (1 - n); // n=+1 -> top, n=-1 -> bottom

    // Fill between center and the thumb to show bend magnitude.
    canvas.drawRect(
      Rect.fromLTRB(0, n >= 0 ? y : centerY, size.width, n >= 0 ? centerY : y),
      Paint()..color = const Color(0x334E9BFF),
    );

    const thumbH = 28.0;
    final top = (y - thumbH / 2).clamp(0.0, size.height - thumbH);
    canvas.drawRRect(
      RRect.fromRectAndRadius(
        Rect.fromLTWH(4, top, size.width - 8, thumbH),
        const Radius.circular(6),
      ),
      Paint()..color = const Color(0xFF4E9BFF),
    );
  }

  @override
  bool shouldRepaint(_BendStripPainter oldDelegate) => false;
}
