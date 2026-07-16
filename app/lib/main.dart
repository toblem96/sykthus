import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import 'skjermer/intro_screen.dart';
import 'spill/meta.dart';
import 'theme.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await meta.last();
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);
  runApp(const SykthusApp());
}

class SykthusApp extends StatelessWidget {
  const SykthusApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SYKTHUS',
      debugShowCheckedModeBanner: false,
      theme: sykthusTema(),
      home: const IntroScreen(),
    );
  }
}
