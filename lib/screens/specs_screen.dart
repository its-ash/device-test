import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

import '../state/probe_controller.dart';

class SpecsScreen extends StatelessWidget {
  const SpecsScreen({super.key, required this.controller});

  final ProbeController controller;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: controller,
      builder: (context, _) {
        final s = controller.summary;
        if (s == null) return const Center(child: UiSpinner());
        return ListView(
          padding: const EdgeInsets.fromLTRB(UiSpace.page, UiSpace.sm, UiSpace.page, UiSpace.xxl),
          children: [
            UiListGroup(
              header: 'System & SoC',
              children: [
                UiListTile('Device', icon: Icons.smartphone_rounded, value: '${s.brand} ${s.model}'),
                UiListTile('Processor / SoC', icon: Icons.developer_board_rounded, value: s.soc),
                UiListTile('Android', icon: Icons.android_rounded, value: s.androidVersion),
                UiListTile('CPU Cores', icon: Icons.memory_rounded, value: '${s.cpus} cores'),
                UiListTile('ABIs', icon: Icons.code_rounded, subtitle: s.abis),
                UiListTile('Widevine DRM', icon: Icons.verified_user_rounded, value: s.widevine),
              ],
            ),
            const UiGap(UiSpace.lg),
            UiListGroup(
              header: 'Display & Battery',
              children: [
                UiListTile('Resolution', icon: Icons.aspect_ratio_rounded, value: s.resolution),
                UiListTile(
                  'Refresh Rate',
                  icon: Icons.shutter_speed_rounded,
                  value: '${s.refreshHz.toStringAsFixed(0)} Hz (max ${s.maxRefreshHz.toStringAsFixed(0)} Hz)',
                ),
                UiListTile('Battery Level & Health', icon: Icons.battery_std_rounded, value: '${s.batteryPct}% · ${s.batteryHealth}'),
                UiListTile('Battery Temp & Voltage', icon: Icons.thermostat_rounded, value: '${s.batteryTempC.toStringAsFixed(1)} °C · ${s.batteryMv} mV'),
              ],
            ),
            const UiGap(UiSpace.lg),
            UiListGroup(
              header: 'Cameras, Radios & Biometrics',
              children: [
                UiListTile(
                  'Camera Modules (${s.cameras.length})',
                  icon: Icons.camera_alt_rounded,
                  subtitle: s.cameras.isEmpty ? 'None reported' : s.cameras.join(' · '),
                ),
                UiListTile('LED Flash', icon: Icons.flash_on_rounded, value: s.hasFlash ? 'Present' : 'No'),
                UiListTile('Wi-Fi', icon: Icons.wifi_rounded, value: s.wifiOn ? 'Connected / On' : 'Off'),
                UiListTile('Bluetooth', icon: Icons.bluetooth_rounded, value: s.hasBluetooth ? 'Present' : 'No'),
                UiListTile('NFC', icon: Icons.nfc_rounded, value: s.nfcStatus),
                UiListTile('GPS Receiver', icon: Icons.gps_fixed_rounded, value: s.hasGps ? 'Present' : 'No'),
                UiListTile('Fingerprint Hardware', icon: Icons.fingerprint_rounded, value: s.hasFingerprint ? 'Present' : 'No'),
              ],
            ),
          ],
        );
      },
    );
  }
}
