package com.itsash.probe

import android.Manifest
import android.bluetooth.BluetoothManager
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.location.LocationManager
import android.media.AudioAttributes
import android.media.AudioFormat
import android.media.AudioManager
import android.media.AudioRecord
import android.media.AudioTrack
import android.media.MediaDrm
import android.media.MediaRecorder
import android.net.wifi.WifiManager
import android.nfc.NfcAdapter
import android.os.BatteryManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.view.KeyEvent
import android.view.WindowManager
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import java.util.UUID
import java.util.concurrent.Executors
import kotlin.math.abs
import kotlin.math.log10
import kotlin.math.sin
import kotlin.math.sqrt

class MainActivity : FlutterActivity(), SensorEventListener {
    private val io = Executors.newSingleThreadExecutor()
    private lateinit var sensorManager: SensorManager
    private var eventSink: EventChannel.EventSink? = null
    private val lastEmit = HashMap<Int, Long>()
    @Volatile private var interceptVolumeKeys = false
    private var torchCameraId: String? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        sensorManager = getSystemService(Context.SENSOR_SERVICE) as SensorManager
        val messenger = flutterEngine.dartExecutor.binaryMessenger

        MethodChannel(messenger, "com.itsash.probe/hw").setMethodCallHandler { call, result ->
            when (call.method) {
                "summary" -> io.execute {
                    val m = collectSummary()
                    runOnUiThread { result.success(m) }
                }
                "setTorch" -> {
                    val on = call.argument<Boolean>("on") ?: false
                    result.success(setTorch(on))
                }
                "vibrate" -> {
                    result.success(vibrateTest())
                }
                "playTone" -> {
                    val mode = call.argument<String>("mode") ?: "stereo"
                    io.execute {
                        val ok = playAudioTest(mode)
                        runOnUiThread { result.success(ok) }
                    }
                }
                "requestMicPermission" -> {
                    if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) == PackageManager.PERMISSION_GRANTED) {
                        result.success(true)
                    } else {
                        ActivityCompat.requestPermissions(this, arrayOf(Manifest.permission.RECORD_AUDIO), 901)
                        result.success(false)
                    }
                }
                "sampleMic" -> io.execute {
                    val db = sampleMicrophone()
                    runOnUiThread { result.success(db) }
                }
                "interceptKeys" -> {
                    interceptVolumeKeys = call.argument<Boolean>("on") ?: false
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        EventChannel(messenger, "com.itsash.probe/sensors").setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
                eventSink = events
                registerLiveSensors()
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
                sensorManager.unregisterListener(this@MainActivity)
            }
        })
    }

    override fun onDestroy() {
        sensorManager.unregisterListener(this)
        setTorch(false)
        io.shutdownNow()
        super.onDestroy()
    }

    override fun onKeyDown(keyCode: Int, event: KeyEvent?): Boolean {
        if (interceptVolumeKeys) {
            if (keyCode == KeyEvent.KEYCODE_VOLUME_UP) {
                eventSink?.success(mapOf("kind" to "key", "key" to "volume_up"))
                return true
            }
            if (keyCode == KeyEvent.KEYCODE_VOLUME_DOWN) {
                eventSink?.success(mapOf("kind" to "key", "key" to "volume_down"))
                return true
            }
        }
        return super.onKeyDown(keyCode, event)
    }

    private fun registerLiveSensors() {
        val types = intArrayOf(
            Sensor.TYPE_ACCELEROMETER,
            Sensor.TYPE_GYROSCOPE,
            Sensor.TYPE_MAGNETIC_FIELD,
            Sensor.TYPE_PROXIMITY,
            Sensor.TYPE_LIGHT,
            Sensor.TYPE_PRESSURE,
        )
        for (t in types) {
            sensorManager.getDefaultSensor(t)?.let {
                sensorManager.registerListener(this, it, SensorManager.SENSOR_DELAY_UI)
            }
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val sink = eventSink ?: return
        val now = System.currentTimeMillis()
        val prev = lastEmit[event.sensor.type] ?: 0L
        if (event.sensor.type != Sensor.TYPE_PROXIMITY && now - prev < 80L) return
        lastEmit[event.sensor.type] = now

        val name = when (event.sensor.type) {
            Sensor.TYPE_ACCELEROMETER -> "accelerometer"
            Sensor.TYPE_GYROSCOPE -> "gyroscope"
            Sensor.TYPE_MAGNETIC_FIELD -> "magnetometer"
            Sensor.TYPE_PROXIMITY -> "proximity"
            Sensor.TYPE_LIGHT -> "light"
            Sensor.TYPE_PRESSURE -> "barometer"
            else -> return
        }
        val vals = event.values.map { it.toDouble() }
        sink.success(
            mapOf(
                "kind" to "sensor",
                "sensor" to name,
                "values" to vals,
                "maxRange" to event.sensor.maximumRange.toDouble(),
            ),
        )
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {}

    private fun setTorch(on: Boolean): Boolean {
        return try {
            val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            if (torchCameraId == null) {
                torchCameraId = cm.cameraIdList.firstOrNull { id ->
                    cm.getCameraCharacteristics(id).get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true
                }
            }
            val id = torchCameraId ?: return false
            cm.setTorchMode(id, on)
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun vibrateTest(): Boolean {
        return try {
            val vib: Vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                (getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager).defaultVibrator
            } else {
                @Suppress("DEPRECATION")
                getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
            }
            if (!vib.hasVibrator()) return false
            vib.vibrate(VibrationEffect.createWaveform(longArrayOf(0, 90, 70, 120, 70, 180), -1))
            true
        } catch (_: Exception) {
            false
        }
    }

    private fun playAudioTest(mode: String): Boolean {
        val am = getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val sampleRate = 44100
        val frames = (sampleRate * 0.55).toInt()
        val pcm = ShortArray(frames * 2)
        val freq = if (mode == "earpiece") 660.0 else 784.0
        for (i in 0 until frames) {
            val env = if (i < 1200) i / 1200.0 else if (i > frames - 1200) (frames - i) / 1200.0 else 1.0
            val sample = (sin(2.0 * Math.PI * freq * i / sampleRate) * 21000.0 * env).toInt().toShort()
            pcm[i * 2] = if (mode == "right") 0 else sample
            pcm[i * 2 + 1] = if (mode == "left") 0 else sample
        }

        val prevMode = am.mode
        return try {
            if (mode == "earpiece") {
                am.mode = AudioManager.MODE_IN_COMMUNICATION
                @Suppress("DEPRECATION")
                am.isSpeakerphoneOn = false
            }
            val usage = if (mode == "earpiece") AudioAttributes.USAGE_VOICE_COMMUNICATION else AudioAttributes.USAGE_MEDIA
            val track = AudioTrack.Builder()
                .setAudioAttributes(
                    AudioAttributes.Builder()
                        .setUsage(usage)
                        .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
                        .build(),
                )
                .setAudioFormat(
                    AudioFormat.Builder()
                        .setEncoding(AudioFormat.ENCODING_PCM_16BIT)
                        .setSampleRate(sampleRate)
                        .setChannelMask(AudioFormat.CHANNEL_OUT_STEREO)
                        .build(),
                )
                .setBufferSizeInBytes(pcm.size * 2)
                .setTransferMode(AudioTrack.MODE_STATIC)
                .build()
            track.write(pcm, 0, pcm.size)
            track.play()
            Thread.sleep(620)
            track.stop()
            track.release()
            true
        } catch (_: Exception) {
            false
        } finally {
            if (mode == "earpiece") {
                am.mode = prevMode
            }
        }
    }

    private fun sampleMicrophone(): Double? {
        if (ContextCompat.checkSelfPermission(this, Manifest.permission.RECORD_AUDIO) != PackageManager.PERMISSION_GRANTED) {
            return null
        }
        val rate = 16000
        val minBuf = AudioRecord.getMinBufferSize(rate, AudioFormat.CHANNEL_IN_MONO, AudioFormat.ENCODING_PCM_16BIT)
        if (minBuf <= 0) return null
        val count = (rate * 0.35).toInt().coerceAtLeast(minBuf / 2)
        val buf = ShortArray(count)
        var rec: AudioRecord? = null
        return try {
            rec = AudioRecord(
                MediaRecorder.AudioSource.MIC,
                rate,
                AudioFormat.CHANNEL_IN_MONO,
                AudioFormat.ENCODING_PCM_16BIT,
                count * 2,
            )
            if (rec.state != AudioRecord.STATE_INITIALIZED) return null
            rec.startRecording()
            val read = rec.read(buf, 0, buf.size)
            rec.stop()
            if (read <= 0) return -90.0
            var sumSq = 0.0
            for (i in 0 until read) {
                val v = abs(buf[i].toDouble()) / 32768.0
                sumSq += v * v
            }
            val rms = sqrt(sumSq / read).coerceAtLeast(0.00003)
            (20.0 * log10(rms)).coerceIn(-90.0, 0.0)
        } catch (_: Exception) {
            null
        } finally {
            rec?.release()
        }
    }

    private fun collectSummary(): Map<String, Any> {
        val dm = resources.displayMetrics
        val wm = getSystemService(Context.WINDOW_SERVICE) as WindowManager
        @Suppress("DEPRECATION")
        val display = wm.defaultDisplay
        @Suppress("DEPRECATION")
        val refreshHz = display.refreshRate.toDouble()
        @Suppress("DEPRECATION")
        val maxHz = display.supportedModes.maxOfOrNull { it.refreshRate.toDouble() } ?: refreshHz

        val batt = registerReceiver(null, IntentFilter(Intent.ACTION_BATTERY_CHANGED))
        val level = batt?.getIntExtra(BatteryManager.EXTRA_LEVEL, -1) ?: -1
        val scale = batt?.getIntExtra(BatteryManager.EXTRA_SCALE, 100)?.coerceAtLeast(1) ?: 100
        val pct = if (level >= 0) (level * 100) / scale else 0
        val tempC = (batt?.getIntExtra(BatteryManager.EXTRA_TEMPERATURE, 0) ?: 0) / 10.0
        val voltageMv = batt?.getIntExtra(BatteryManager.EXTRA_VOLTAGE, 0) ?: 0
        val healthCode = batt?.getIntExtra(BatteryManager.EXTRA_HEALTH, BatteryManager.BATTERY_HEALTH_UNKNOWN) ?: 0
        val health = when (healthCode) {
            BatteryManager.BATTERY_HEALTH_GOOD -> "Good"
            BatteryManager.BATTERY_HEALTH_OVERHEAT -> "Overheat"
            BatteryManager.BATTERY_HEALTH_DEAD -> "Dead"
            BatteryManager.BATTERY_HEALTH_OVER_VOLTAGE -> "Over-voltage"
            else -> "Normal"
        }

        val cm = getSystemService(Context.CAMERA_SERVICE) as CameraManager
        val cameras = ArrayList<String>()
        var hasFlash = false
        try {
            for (id in cm.cameraIdList) {
                val c = cm.getCameraCharacteristics(id)
                if (c.get(CameraCharacteristics.FLASH_INFO_AVAILABLE) == true) hasFlash = true
                val facing = when (c.get(CameraCharacteristics.LENS_FACING)) {
                    CameraCharacteristics.LENS_FACING_FRONT -> "Front"
                    CameraCharacteristics.LENS_FACING_BACK -> "Rear"
                    else -> "External"
                }
                val size = c.get(CameraCharacteristics.SENSOR_INFO_PIXEL_ARRAY_SIZE)
                val mp = if (size != null) ((size.width.toLong() * size.height.toLong()) / 100_000L) / 10.0 else 0.0
                cameras.add(if (mp > 0) "$facing #$id (${mp} MP)" else "$facing #$id")
            }
        } catch (_: Exception) {
        }

        val wifi = (applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager)?.isWifiEnabled == true
        val bt = (getSystemService(Context.BLUETOOTH_SERVICE) as? BluetoothManager)?.adapter != null
        val nfcAdapter = NfcAdapter.getDefaultAdapter(this)
        val nfc = when {
            nfcAdapter == null -> "Not present"
            nfcAdapter.isEnabled -> "Enabled"
            else -> "Off (Hardware present)"
        }
        val lm = getSystemService(Context.LOCATION_SERVICE) as LocationManager
        val gps = lm.allProviders.contains(LocationManager.GPS_PROVIDER)
        val fingerprint = packageManager.hasSystemFeature(PackageManager.FEATURE_FINGERPRINT)

        var widevine = "Unavailable"
        try {
            val uuid = UUID(-0x121074568629b532L, -0x5c37d8232ae2de13L)
            val drm = MediaDrm(uuid)
            widevine = drm.getPropertyString("securityLevel")
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.P) drm.close() else @Suppress("DEPRECATION") drm.release()
        } catch (_: Exception) {
        }

        val sensors = sensorManager.getSensorList(Sensor.TYPE_ALL).map { s ->
            mapOf(
                "name" to s.name,
                "vendor" to s.vendor,
                "type" to s.type,
                "powerMa" to s.power.toDouble(),
            )
        }

        val soc = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) Build.SOC_MODEL else Build.HARDWARE

        return mapOf(
            "brand" to Build.MANUFACTURER.replaceFirstChar { it.uppercase() },
            "model" to Build.MODEL,
            "soc" to soc,
            "androidVersion" to "Android ${Build.VERSION.RELEASE} (API ${Build.VERSION.SDK_INT})",
            "cpus" to Runtime.getRuntime().availableProcessors(),
            "abis" to Build.SUPPORTED_ABIS.joinToString(", "),
            "resolution" to "${dm.widthPixels} × ${dm.heightPixels} (${dm.densityDpi} dpi)",
            "refreshHz" to refreshHz,
            "maxRefreshHz" to maxHz,
            "batteryPct" to pct,
            "batteryTempC" to tempC,
            "batteryMv" to voltageMv,
            "batteryHealth" to health,
            "cameras" to cameras,
            "hasFlash" to hasFlash,
            "wifiOn" to wifi,
            "hasBluetooth" to bt,
            "nfcStatus" to nfc,
            "hasGps" to gps,
            "hasFingerprint" to fingerprint,
            "widevine" to widevine,
            "sensors" to sensors,
            "hasAccelerometer" to (sensorManager.getDefaultSensor(Sensor.TYPE_ACCELEROMETER) != null),
            "hasGyroscope" to (sensorManager.getDefaultSensor(Sensor.TYPE_GYROSCOPE) != null),
            "hasMagnetometer" to (sensorManager.getDefaultSensor(Sensor.TYPE_MAGNETIC_FIELD) != null),
            "hasProximity" to (sensorManager.getDefaultSensor(Sensor.TYPE_PROXIMITY) != null),
            "hasLight" to (sensorManager.getDefaultSensor(Sensor.TYPE_LIGHT) != null),
            "hasBarometer" to (sensorManager.getDefaultSensor(Sensor.TYPE_PRESSURE) != null),
        )
    }
}
