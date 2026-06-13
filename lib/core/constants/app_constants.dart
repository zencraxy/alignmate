class AppConstants {
  // Python Backend Server
  static const String pythonServerUrl = 'http://localhost:5000';

  // Hive Boxes
  static const String sessionsBox = 'alignmate_sessions';
  static const String settingsBox = 'alignmate_settings';

  // Platform Channel
  static const String channelName = 'com.alignmate/posture_service';
  static const String methodStartBackground = 'startBackgroundDetection';
  static const String methodStopBackground = 'stopBackgroundDetection';
  static const String methodTriggerVibration = 'triggerVibrationPattern';
  static const String methodGetCameraInfo = 'getDeviceCameraInfo';

  // Default Posture Thresholds
  static const double defaultNeckThreshold = 15.0; // Degrees
  static const double defaultShoulderThreshold = 10.0; // Degrees
  static const double defaultConfidenceThreshold = 0.3; // Min confidence for MoveNet keypoints
  static const int defaultAlertDelaySeconds = 5; // Seconds of continuous bad posture before alert

  // Notification Constants
  static const String notificationChannelId = 'posture_alerts';
  static const String notificationChannelName = 'Posture Alerts';
  static const String notificationChannelDesc = 'Alerts for when bad sitting posture is detected';
  static const int postureNotificationId = 1001;
  static const int backgroundServiceNotificationId = 1002;
}
