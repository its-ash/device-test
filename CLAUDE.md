# Device Test (package: probe / com.itsash.probe)

Interactive Pass/Fail mobile hardware and sensor diagnostic tester.

## Layout

- `lib/core/probe_models.dart`: 15 interactive test definitions, `TestVerdict`, `HardwareSummary`, `SensorMeta`.
- `lib/platform/probe_platform.dart`: `ProbePlatform` & `ProbeChannel` (`com.itsash.probe/hw` + EventChannel `com.itsash.probe/sensors`).
- `lib/state/probe_controller.dart`: Verdict persistence, live sensor stream aggregation, shareable diagnostic report builder.
- `lib/screens/`: 3-tab `UiShell` (`Checkup`, `Sensors`, `Specs`), `TestRunnerScreen`, `SettingsScreen`.
- `android/.../MainActivity.kt`: Pure Android SDK hardware probes (`SensorManager`, `CameraManager`, `AudioTrack` L/R/earpiece, `AudioRecord` dBFS, `Vibrator`, `MediaDrm` Widevine, `NfcAdapter`, key intercept).

## Commands

- `make run`, `make test`, `make build`, `make clean`, `make deploy` (via `store.mk`).
