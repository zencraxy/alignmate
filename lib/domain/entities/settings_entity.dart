class SettingsEntity {
  final double neckThreshold;
  final double shoulderThreshold;
  final int alertDelaySeconds;
  final bool isVibrationEnabled;
  final bool isNotificationEnabled;
  final double forwardHeadSensitivity; // Percentage decrease to trigger alert (e.g. 0.15 = 15%)
  final double? baselineNoseToShoulderRatio;
  final double? baselineNeckTilt;
  final String serverUrl;

  const SettingsEntity({
    required this.neckThreshold,
    required this.shoulderThreshold,
    required this.alertDelaySeconds,
    required this.isVibrationEnabled,
    required this.isNotificationEnabled,
    required this.forwardHeadSensitivity,
    this.baselineNoseToShoulderRatio,
    this.baselineNeckTilt,
    required this.serverUrl,
  });

  SettingsEntity copyWith({
    double? neckThreshold,
    double? shoulderThreshold,
    int? alertDelaySeconds,
    bool? isVibrationEnabled,
    bool? isNotificationEnabled,
    double? forwardHeadSensitivity,
    double? baselineNoseToShoulderRatio,
    double? baselineNeckTilt,
    String? serverUrl,
  }) {
    return SettingsEntity(
      neckThreshold: neckThreshold ?? this.neckThreshold,
      shoulderThreshold: shoulderThreshold ?? this.shoulderThreshold,
      alertDelaySeconds: alertDelaySeconds ?? this.alertDelaySeconds,
      isVibrationEnabled: isVibrationEnabled ?? this.isVibrationEnabled,
      isNotificationEnabled: isNotificationEnabled ?? this.isNotificationEnabled,
      forwardHeadSensitivity: forwardHeadSensitivity ?? this.forwardHeadSensitivity,
      baselineNoseToShoulderRatio: baselineNoseToShoulderRatio ?? this.baselineNoseToShoulderRatio,
      baselineNeckTilt: baselineNeckTilt ?? this.baselineNeckTilt,
      serverUrl: serverUrl ?? this.serverUrl,
    );
  }
}
