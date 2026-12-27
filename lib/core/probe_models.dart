import 'package:flutter/material.dart';
import 'package:theme/theme.dart';

enum TestVerdict {
  untested('Untested', UiStatus.neutral),
  passed('Pass', UiStatus.success),
  failed('Fail', UiStatus.danger),
  notPresent('N/A', UiStatus.warning);

  const TestVerdict(this.label, this.status);
  final String label;
  final UiStatus status;
}

class ProbeTestDef {
  const ProbeTestDef({
    required this.id,
    required this.group,
    required this.title,
    required this.subtitle,
    required this.icon,
  });

  final String id;
  final String group;
  final String title;
  final String subtitle;
  final IconData icon;
}

const List<ProbeTestDef> allProbeTests = [
  ProbeTestDef(
    id: 'pixels',
    group: 'Display & Touch',
    title: 'Dead Pixels',
    subtitle: 'Full-screen RGB, white & black color sweep',
    icon: Icons.palette_rounded,
  ),
  ProbeTestDef(
    id: 'touch_grid',
    group: 'Display & Touch',
    title: 'Touch Digitizer Grid',
    subtitle: 'Paint every screen zone to spot dead strips',
    icon: Icons.grid_on_rounded,
  ),
  ProbeTestDef(
    id: 'multitouch',
    group: 'Display & Touch',
    title: 'Multi-Touch',
    subtitle: 'Place 3 or more fingers simultaneously',
    icon: Icons.touch_app_rounded,
  ),
  ProbeTestDef(
    id: 'speakers',
    group: 'Audio & Haptics',
    title: 'Stereo Speakers',
    subtitle: 'Left, right and stereo channel tone check',
    icon: Icons.volume_up_rounded,
  ),
  ProbeTestDef(
    id: 'earpiece',
    group: 'Audio & Haptics',
    title: 'Call Earpiece',
    subtitle: 'Top receiver voice-channel tone check',
    icon: Icons.phone_in_talk_rounded,
  ),
  ProbeTestDef(
    id: 'microphone',
    group: 'Audio & Haptics',
    title: 'Microphone',
    subtitle: 'Speak or clap to verify live dBFS pickup',
    icon: Icons.mic_rounded,
  ),
  ProbeTestDef(
    id: 'vibration',
    group: 'Audio & Haptics',
    title: 'Vibration Motor',
    subtitle: 'Three-pulse haptic waveform check',
    icon: Icons.vibration_rounded,
  ),
  ProbeTestDef(
    id: 'flashlight',
    group: 'Hardware & Controls',
    title: 'LED Flashlight',
    subtitle: 'Toggle rear camera torch on and off',
    icon: Icons.flashlight_on_rounded,
  ),
  ProbeTestDef(
    id: 'buttons',
    group: 'Hardware & Controls',
    title: 'Volume Buttons',
    subtitle: 'Press physical Volume Up and Volume Down',
    icon: Icons.linear_scale_rounded,
  ),
  ProbeTestDef(
    id: 'accelerometer',
    group: 'Sensors',
    title: 'Accelerometer',
    subtitle: 'Tilt phone along X, Y and Z axes',
    icon: Icons.screen_rotation_rounded,
  ),
  ProbeTestDef(
    id: 'gyroscope',
    group: 'Sensors',
    title: 'Gyroscope',
    subtitle: 'Rotate phone to verify 3-axis angular rate',
    icon: Icons.threesixty_rounded,
  ),
  ProbeTestDef(
    id: 'magnetometer',
    group: 'Sensors',
    title: 'Magnetometer',
    subtitle: 'Verify magnetic field strength in µT',
    icon: Icons.explore_rounded,
  ),
  ProbeTestDef(
    id: 'proximity',
    group: 'Sensors',
    title: 'Proximity Sensor',
    subtitle: 'Cover and uncover top bezel with your hand',
    icon: Icons.sensors_rounded,
  ),
  ProbeTestDef(
    id: 'light',
    group: 'Sensors',
    title: 'Ambient Light',
    subtitle: 'Verify illuminance sensor in lux',
    icon: Icons.light_mode_rounded,
  ),
  ProbeTestDef(
    id: 'barometer',
    group: 'Sensors',
    title: 'Barometer',
    subtitle: 'Atmospheric pressure in hPa',
    icon: Icons.speed_rounded,
  ),
];

class SensorMeta {
  const SensorMeta({required this.name, required this.vendor, required this.powerMa});
  final String name;
  final String vendor;
  final double powerMa;

  factory SensorMeta.fromMap(Map<Object?, Object?> m) => SensorMeta(
    name: (m['name'] as String?) ?? 'Sensor',
    vendor: (m['vendor'] as String?) ?? '',
    powerMa: (m['powerMa'] as num?)?.toDouble() ?? 0,
  );
}

class HardwareSummary {
  const HardwareSummary({
    required this.brand,
    required this.model,
    required this.soc,
    required this.androidVersion,
    required this.cpus,
    required this.abis,
    required this.resolution,
    required this.refreshHz,
    required this.maxRefreshHz,
    required this.batteryPct,
    required this.batteryTempC,
    required this.batteryMv,
    required this.batteryHealth,
    required this.cameras,
    required this.hasFlash,
    required this.wifiOn,
    required this.hasBluetooth,
    required this.nfcStatus,
    required this.hasGps,
    required this.hasFingerprint,
    required this.widevine,
    required this.sensors,
    required this.hasAccelerometer,
    required this.hasGyroscope,
    required this.hasMagnetometer,
    required this.hasProximity,
    required this.hasLight,
    required this.hasBarometer,
  });

  final String brand;
  final String model;
  final String soc;
  final String androidVersion;
  final int cpus;
  final String abis;
  final String resolution;
  final double refreshHz;
  final double maxRefreshHz;
  final int batteryPct;
  final double batteryTempC;
  final int batteryMv;
  final String batteryHealth;
  final List<String> cameras;
  final bool hasFlash;
  final bool wifiOn;
  final bool hasBluetooth;
  final String nfcStatus;
  final bool hasGps;
  final bool hasFingerprint;
  final String widevine;
  final List<SensorMeta> sensors;
  final bool hasAccelerometer;
  final bool hasGyroscope;
  final bool hasMagnetometer;
  final bool hasProximity;
  final bool hasLight;
  final bool hasBarometer;

  bool supportsTest(String id) => switch (id) {
    'flashlight' => hasFlash,
    'accelerometer' => hasAccelerometer,
    'gyroscope' => hasGyroscope,
    'magnetometer' => hasMagnetometer,
    'proximity' => hasProximity,
    'light' => hasLight,
    'barometer' => hasBarometer,
    _ => true,
  };

  factory HardwareSummary.fromMap(Map<Object?, Object?> m) => HardwareSummary(
    brand: (m['brand'] as String?) ?? 'Android',
    model: (m['model'] as String?) ?? 'Device',
    soc: (m['soc'] as String?) ?? 'Unknown SoC',
    androidVersion: (m['androidVersion'] as String?) ?? 'Android',
    cpus: (m['cpus'] as num?)?.toInt() ?? 0,
    abis: (m['abis'] as String?) ?? 'arm64-v8a',
    resolution: (m['resolution'] as String?) ?? '',
    refreshHz: (m['refreshHz'] as num?)?.toDouble() ?? 60,
    maxRefreshHz: (m['maxRefreshHz'] as num?)?.toDouble() ?? 60,
    batteryPct: (m['batteryPct'] as num?)?.toInt() ?? 0,
    batteryTempC: (m['batteryTempC'] as num?)?.toDouble() ?? 0,
    batteryMv: (m['batteryMv'] as num?)?.toInt() ?? 0,
    batteryHealth: (m['batteryHealth'] as String?) ?? 'Good',
    cameras: ((m['cameras'] as List?) ?? const []).cast<String>(),
    hasFlash: (m['hasFlash'] as bool?) ?? true,
    wifiOn: (m['wifiOn'] as bool?) ?? false,
    hasBluetooth: (m['hasBluetooth'] as bool?) ?? true,
    nfcStatus: (m['nfcStatus'] as String?) ?? 'Unknown',
    hasGps: (m['hasGps'] as bool?) ?? true,
    hasFingerprint: (m['hasFingerprint'] as bool?) ?? false,
    widevine: (m['widevine'] as String?) ?? 'Unavailable',
    sensors: [
      for (final s in (m['sensors'] as List?) ?? const [])
        if (s is Map) SensorMeta.fromMap(s),
    ],
    hasAccelerometer: (m['hasAccelerometer'] as bool?) ?? true,
    hasGyroscope: (m['hasGyroscope'] as bool?) ?? true,
    hasMagnetometer: (m['hasMagnetometer'] as bool?) ?? true,
    hasProximity: (m['hasProximity'] as bool?) ?? true,
    hasLight: (m['hasLight'] as bool?) ?? true,
    hasBarometer: (m['hasBarometer'] as bool?) ?? false,
  );
}
