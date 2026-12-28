import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:theme/theme.dart';

import 'platform/probe_platform.dart';
import 'screens/home_screen.dart';
import 'state/probe_controller.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final prefs = await SharedPreferences.getInstance();
  final controller = ProbeController(const ProbeChannel(), prefs: prefs);
  await controller.init();
  runApp(ProbeApp(controller: controller));
}

class ProbeApp extends StatelessWidget {
  const ProbeApp({super.key, required this.controller});

  final ProbeController controller;

  @override
  Widget build(BuildContext context) {
    return UiApp(
      title: 'Device Test',
      home: HomeScreen(controller: controller),
    );
  }
}
