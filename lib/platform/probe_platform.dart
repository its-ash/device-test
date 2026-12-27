import 'package:flutter/services.dart';

import '../core/probe_models.dart';

abstract class ProbePlatform {
  Future<HardwareSummary> summary();
  Future<bool> setTorch(bool on);
  Future<bool> vibrate();
  Future<bool> playTone(String mode);
  Future<bool> requestMicPermission();
  Future<double?> sampleMic();
  Future<void> interceptKeys(bool on);
  Stream<Map<String, Object?>> get events;
}

class ProbeChannel implements ProbePlatform {
  const ProbeChannel();

  static const _ch = MethodChannel('com.itsash.probe/hw');
  static const _ev = EventChannel('com.itsash.probe/sensors');

  @override
  Future<HardwareSummary> summary() async {
    final m = await _ch.invokeMapMethod<Object?, Object?>('summary');
    return HardwareSummary.fromMap(m ?? const {});
  }

  @override
  Future<bool> setTorch(bool on) async => (await _ch.invokeMethod<bool>('setTorch', {'on': on})) ?? false;

  @override
  Future<bool> vibrate() async => (await _ch.invokeMethod<bool>('vibrate')) ?? false;

  @override
  Future<bool> playTone(String mode) async => (await _ch.invokeMethod<bool>('playTone', {'mode': mode})) ?? false;

  @override
  Future<bool> requestMicPermission() async => (await _ch.invokeMethod<bool>('requestMicPermission')) ?? false;

  @override
  Future<double?> sampleMic() => _ch.invokeMethod<double>('sampleMic');

  @override
  Future<void> interceptKeys(bool on) => _ch.invokeMethod<void>('interceptKeys', {'on': on});

  @override
  Stream<Map<String, Object?>> get events =>
      _ev.receiveBroadcastStream().map((e) => (e as Map).cast<String, Object?>());
}
