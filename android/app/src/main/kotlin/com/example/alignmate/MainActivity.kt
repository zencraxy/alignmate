package com.example.alignmate

import android.content.Context
import android.content.Intent
import android.hardware.camera2.CameraCharacteristics
import android.hardware.camera2.CameraManager
import android.os.Build
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    private val CHANNEL = "com.alignmate/posture_service"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL).setMethodCallHandler { call, result ->
            when (call.method) {
                "startBackgroundDetection" -> {
                    startBackgroundService()
                    result.success(null)
                }
                "stopBackgroundDetection" -> {
                    stopBackgroundService()
                    result.success(null)
                }
                "triggerVibrationPattern" -> {
                    val patternList = call.argument<List<Long>>("pattern")
                    if (patternList != null) {
                        vibratePattern(patternList.toLongArray())
                        result.success(null)
                    } else {
                        result.error("INVALID_ARGUMENT", "Vibration pattern is missing", null)
                    }
                }
                "getDeviceCameraInfo" -> {
                    val cameraInfo = getCameraInfo()
                    result.success(cameraInfo)
                }
                else -> {
                    result.notImplemented()
                }
            }
        }
    }

    private fun startBackgroundService() {
        val intent = Intent(this, PostureService::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopBackgroundService() {
        val intent = Intent(this, PostureService::class.java)
        stopService(intent)
    }

    private fun vibratePattern(pattern: LongArray) {
        val vibrator = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
            val vibratorManager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
            vibratorManager.defaultVibrator
        } else {
            @Suppress("DEPRECATION")
            getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            // Android O requires an amplitude pattern, we use -1 for default
            val amplitudes = IntArray(pattern.size) { index ->
                if (index % 2 == 1) 255 else 0 // Vibrate at max amplitude, pause at 0
            }
            vibrator.vibrate(VibrationEffect.createWaveform(pattern, amplitudes, -1))
        } else {
            @Suppress("DEPRECATION")
            vibrator.vibrate(pattern, -1)
        }
    }

    private fun getCameraInfo(): Map<String, Any> {
        val info = mutableMapOf<String, Any>()
        try {
            val cameraManager = getSystemService(Context.CAMERA_SERVICE) as CameraManager
            for (cameraId in cameraManager.cameraIdList) {
                val characteristics = cameraManager.getCameraCharacteristics(cameraId)
                val facing = characteristics.get(CameraCharacteristics.LENS_FACING)
                
                // We focus on the front-facing camera for posture tracking
                if (facing == CameraCharacteristics.LENS_FACING_FRONT) {
                    val sensorOrientation = characteristics.get(CameraCharacteristics.SENSOR_ORIENTATION) ?: 90
                    info["sensorOrientation"] = sensorOrientation
                    info["cameraId"] = cameraId
                    info["facing"] = "front"
                    break
                }
            }
        } catch (e: Exception) {
            info["error"] = e.message ?: "Unknown camera error"
        }
        return info
    }
}
