import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../state/probe_controller.dart';

class SensorsScreen extends StatelessWidget {
  const SensorsScreen({super.key, required this.controller});

  final ProbeController controller;

  String _fmt(List<double>? v, String unit) {
    if (v == null || v.isEmpty) return '—';
    if (v.length == 1) return '${v[0].toStringAsFixed(1)} $unit';
    return '${v.take(3).map((x) => x.toStringAsFixed(2)).join(', ')} $unit';
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.summary;
        if (s == null) return const Center(child: UiSpinner());
        final live = controller.liveSensors;
        return ListView(
          padding: const EdgeInsets.fromLTRB(UiSpace.page, UiSpace.sm, UiSpace.page, UiSpace.xxl),
          children: [
            UiListGroup(
              header: 'Live Sensor Stream',
              children: [
                UiListTile('Accelerometer', icon: Icons.screen_rotation_rounded, subtitle: _fmt(live['accelerometer'], 'm/s²')),
                UiListTile('Gyroscope', icon: Icons.threesixty_rounded, subtitle: _fmt(live['gyroscope'], 'rad/s')),
                UiListTile('Magnetometer', icon: Icons.explore_rounded, subtitle: _fmt(live['magnetometer'], 'µT')),
                UiListTile('Proximity', icon: Icons.sensors_rounded, value: _fmt(live['proximity'], 'cm')),
                UiListTile('Ambient Light', icon: Icons.light_mode_rounded, value: _fmt(live['light'], 'lx')),
                if (s.hasBarometer)
                  UiListTile('Barometer', icon: Icons.speed_rounded, value: _fmt(live['barometer'], 'hPa')),
              ],
            ),
            const UiGap(UiSpace.lg),
            UiListGroup(
              header: 'Hardware Sensors Registered (${s.sensors.length})',
              children: [
                for (final meta in s.sensors)
                  UiListTile(
                    meta.name,
                    subtitle: meta.vendor,
                    icon: Icons.memory_rounded,
                    value: '${meta.powerMa.toStringAsFixed(2)} mA',
                  ),
              ],
            ),
          ],
        );
      },
    );
  }
}
