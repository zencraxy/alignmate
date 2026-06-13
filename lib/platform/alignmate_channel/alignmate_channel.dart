import 'package:flutter/services.dart';
import '../../core/constants/app_constants.dart';

class AlignMateChannel {
  static const MethodChannel _channel = MethodChannel(AppConstants.channelName);

  /// Starts the Android Foreground Service for keeping posture detection active.
  static Future<void> startBackgroundDetection() async {
    try {
      await _channel.invokeMethod(AppConstants.methodStartBackground);
    } on PlatformException catch (e) {
      throw 'Failed to start background service: ${e.message}';
    }
  }

  /// Stops the Android Foreground Service.
  static Future<void> stopBackgroundDetection() async {
    try {
      await _channel.invokeMethod(AppConstants.methodStopBackground);
    } on PlatformException catch (e) {
      throw 'Failed to stop background service: ${e.message}';
    }
  }

  /// Triggers a vibration pattern.
  /// [pattern] represents pairs of milliseconds: [delay, vibrate, pause, vibrate, ...]
  static Future<void> triggerVibrationPattern(List<int> pattern) async {
    try {
      await _channel.invokeMethod(
        AppConstants.methodTriggerVibration,
        {'pattern': pattern},
      );
    } on PlatformException catch (e) {
      throw 'Failed to trigger vibration: ${e.message}';
    }
  }

  /// Retrieves camera characteristic orientation and configuration from the device.
  static Future<Map<String, dynamic>> getDeviceCameraInfo() async {
    try {
      final Map<dynamic, dynamic>? info =
          await _channel.invokeMethod<Map<dynamic, dynamic>>(AppConstants.methodGetCameraInfo);
      return Map<String, dynamic>.from(info ?? {});
    } on PlatformException catch (e) {
      throw 'Failed to query camera details: ${e.message}';
    }
  }
}
