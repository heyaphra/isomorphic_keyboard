import 'package:flutter/material.dart';

/// All-notes-off. Wired to [VoiceManager.panic] (via the parent) plus clearing
/// the lit pads.
class PanicButton extends StatelessWidget {
  const PanicButton({super.key, required this.onPressed});

  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return IconButton.filled(
      onPressed: onPressed,
      icon: const Icon(Icons.stop_circle_outlined),
      tooltip: 'Panic — all notes off',
      style: IconButton.styleFrom(
        backgroundColor: const Color(0xFFB3261E),
        foregroundColor: Colors.white,
      ),
    );
  }
}
