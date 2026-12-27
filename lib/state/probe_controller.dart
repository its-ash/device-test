import 'dart:async';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../core/probe_models.dart';
import '../platform/probe_platform.dart';

class ProbeController extends ChangeNotifier {
  ProbeController(this.platform, {this.prefs});

  final ProbePlatform platform;
  final SharedPreferences? prefs;

  HardwareSummary? summary;
  final Map<String, TestVerdict> verdicts = {};
  final Map<String, List<double>> liveSensors = {};
  final Set<String> pressedKeys = {};
  StreamSubscription<Map<String, Object?>>? _sub;

  Future<void> init() async {
    summary = await platform.summary();
    final p = prefs;
    for (final t in allProbeTests) {
      if (!(summary?.supportsTest(t.id) ?? true)) {
        verdicts[t.id] = TestVerdict.notPresent;
      } else {
        final raw = p?.getString('probe.v.${t.id}');
        verdicts[t.id] = TestVerdict.values.firstWhere(
          (v) => v.name == raw,
          orElse: () => TestVerdict.untested,
        );
      }
    }
    _sub = platform.events.listen(_onEvent, onError: (_) {});
    notifyListeners();
  }

  void _onEvent(Map<String, Object?> e) {
    final kind = e['kind'];
    if (kind == 'sensor') {
      final name = e['sensor'] as String?;
      final vals = ((e['values'] as List?) ?? const []).map((v) => (v as num).toDouble()).toList();
      if (name != null) {
        liveSensors[name] = vals;
        notifyListeners();
      }
    } else if (kind == 'key') {
      final key = e['key'] as String?;
      if (key != null) {
        pressedKeys.add(key);
        notifyListeners();
      }
    }
  }

  TestVerdict verdictOf(String id) => verdicts[id] ?? TestVerdict.untested;

  Future<void> setVerdict(String id, TestVerdict v) async {
    verdicts[id] = v;
    await prefs?.setString('probe.v.$id', v.name);
    notifyListeners();
  }

  Future<void> resetAll() async {
    for (final t in allProbeTests) {
      final v = (summary?.supportsTest(t.id) ?? true) ? TestVerdict.untested : TestVerdict.notPresent;
      verdicts[t.id] = v;
      await prefs?.remove('probe.v.${t.id}');
    }
    notifyListeners();
  }

  int get supportedCount => allProbeTests.where((t) => verdictOf(t.id) != TestVerdict.notPresent).length;
  int get passedCount => allProbeTests.where((t) => verdictOf(t.id) == TestVerdict.passed).length;
  int get failedCount => allProbeTests.where((t) => verdictOf(t.id) == TestVerdict.failed).length;
  double get progress => supportedCount == 0 ? 0 : passedCount / supportedCount;

  double magnitudeOf(String sensor) {
    final v = liveSensors[sensor];
    if (v == null || v.isEmpty) return 0;
    var sum = 0.0;
    for (final x in v) {
      sum += x * x;
    }
    return math.sqrt(sum);
  }

  String buildReport() {
    final s = summary;
    final buf = StringBuffer()
      ..writeln('Probe Hardware Diagnostic Report')
      ..writeln('Device: ${s == null ? "Unknown" : "${s.brand} ${s.model} (${s.soc})"}')
      ..writeln('OS: ${s?.androidVersion ?? "Unknown"}')
      ..writeln('Score: $passedCount / $supportedCount passed ($failedCount failed)')
      ..writeln('');
    for (final t in allProbeTests) {
      buf.writeln('- ${t.title}: ${verdictOf(t.id).label}');
    }
    return buf.toString();
  }

  @override
  void dispose() {
    _sub?.cancel();
    super.dispose();
  }
}
