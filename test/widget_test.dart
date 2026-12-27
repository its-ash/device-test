import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:probe/core/probe_models.dart';
import 'package:probe/main.dart';
import 'package:probe/platform/probe_platform.dart';
import 'package:probe/state/probe_controller.dart';
import 'package:theme/theme.dart';

class FakeProbePlatform implements ProbePlatform {
  final ctl = StreamController<Map<String, Object?>>.broadcast();

  @override
  Future<HardwareSummary> summary() async => const HardwareSummary(
    brand: 'Google',
    model: 'Pixel 9',
    soc: 'Tensor G4',
    androidVersion: 'Android 16 (API 36)',
    cpus: 8,
    abis: 'arm64-v8a',
    resolution: '1080 × 2424 (420 dpi)',
    refreshHz: 120,
    maxRefreshHz: 120,
    batteryPct: 88,
    batteryTempC: 29.4,
    batteryMv: 4180,
    batteryHealth: 'Good',
    cameras: ['Rear #0 (50.3 MP)', 'Front #1 (10.5 MP)'],
    hasFlash: true,
    wifiOn: true,
    hasBluetooth: true,
    nfcStatus: 'Enabled',
    hasGps: true,
    hasFingerprint: true,
    widevine: 'L1',
    sensors: [SensorMeta(name: 'BMI260 Accelerometer', vendor: 'Bosch', powerMa: 0.18)],
    hasAccelerometer: true,
    hasGyroscope: true,
    hasMagnetometer: true,
    hasProximity: true,
    hasLight: true,
    hasBarometer: true,
  );

  @override
  Future<bool> setTorch(bool on) async => true;
  @override
  Future<bool> vibrate() async => true;
  @override
  Future<bool> playTone(String mode) async => true;
  @override
  Future<bool> requestMicPermission() async => true;
  @override
  Future<double?> sampleMic() async => -20.0;
  @override
  Future<void> interceptKeys(bool on) async {}
  @override
  Stream<Map<String, Object?>> get events => ctl.stream;
}

void main() {
  UiTypography.useGoogleFonts = false;

  testWidgets('Probe loads summary, marks verdicts and builds report', (tester) async {
    final ctl = ProbeController(FakeProbePlatform());
    await ctl.init();
    await tester.pumpWidget(ProbeApp(controller: ctl));
    await tester.pumpAndSettle();

    expect(find.text('Google Pixel 9'), findsOneWidget);
    expect(find.text('Run Full Checkup'), findsOneWidget);

    await ctl.setVerdict('pixels', TestVerdict.passed);
    expect(ctl.passedCount, 1);
    expect(ctl.buildReport(), contains('Dead Pixels: Pass'));

    await tester.tap(find.text('Specs'));
    await tester.pumpAndSettle();
    expect(find.text('Tensor G4'), findsOneWidget);
  });
}
