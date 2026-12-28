import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../state/probe_controller.dart';
import 'checkup_screen.dart';
import 'sensors_screen.dart';
import 'settings_screen.dart';
import 'specs_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key, required this.controller});

  final ProbeController controller;

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  static const _items = [
    UiNavItem(Icons.fact_check_outlined, 'Checkup', selectedIcon: Icons.fact_check_rounded),
    UiNavItem(Icons.sensors_outlined, 'Sensors', selectedIcon: Icons.sensors_rounded),
    UiNavItem(Icons.developer_board_outlined, 'Specs', selectedIcon: Icons.developer_board_rounded),
  ];

  int _tab = 0;

  @override
  Widget build(BuildContext context) {
    final c = widget.controller;
    return UiShell(
      items: _items,
      index: _tab,
      onChanged: (i) => setState(() => _tab = i),
      appBar: UiAppBar(
        title: _tab == 0 ? 'Device Test' : _items[_tab].label,
        actions: [
          UiIconButton(
            Icons.settings_rounded,
            tooltip: 'Settings',
            onPressed: () => Navigator.of(context).push(
              MaterialPageRoute<void>(builder: (_) => const SettingsScreen()),
            ),
          ),
        ],
      ),
      pages: [
        CheckupScreen(controller: c),
        SensorsScreen(controller: c),
        SpecsScreen(controller: c),
      ],
    );
  }
}
