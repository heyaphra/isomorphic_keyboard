import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'app/play_surface.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.landscapeLeft,
    DeviceOrientation.landscapeRight,
  ]);
  SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersive);
  runApp(const IsoKeyboardApp());
}

class IsoKeyboardApp extends StatelessWidget {
  const IsoKeyboardApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Isomorphic Keyboard',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark(useMaterial3: true),
      home: const PlaySurface(),
    );
  }
}
