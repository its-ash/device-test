# Device Test

Complete mobile hardware and sensor diagnostic suite for Android.

[Website](https://device-test.itsash.in/) · [Download APK](https://github.com/its-ash/device-test/releases/latest/download/device-test.apk) · [Ash Store](https://store.itsash.in/)

## Features

- **Guided 15-Point Hardware Checkup:** Dead-pixel color sweep, edge-to-edge touch digitizer grid, multi-touch counter, stereo Left/Right speakers, call earpiece, microphone dBFS meter, vibration waveform, LED torch and physical volume buttons.
- **Live All-Sensor Dashboard:** Real-time telemetry and auto-pass verification for Accelerometer, Gyroscope, Magnetometer, Proximity, Ambient Light and Barometer, plus all registered `SensorManager` chips.
- **Complete Device & DRM Specs:** SoC, CPU cores, display refresh rate (Hz), Camera2 sensor megapixels, battery temperature/voltage/health, NFC, GPS, biometrics and Widevine L1 DRM check.

## Install

Download [`device-test.apk`](https://github.com/its-ash/device-test/releases/latest/download/device-test.apk) or install from [Ash Store](https://store.itsash.in/).

## Develop

```bash
make run
make test
make build
```

## Release

```bash
make deploy
```

## License

MIT
