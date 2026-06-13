import 'package:hive/hive.dart';
import '../../domain/entities/settings_entity.dart';

part 'settings_model.g.dart';

@HiveType(typeId: 1)
class SettingsModel extends HiveObject {
  @HiveField(0)
  final double neckThreshold;

  @HiveField(1)
  final double shoulderThreshold;

  @HiveField(2)
  final int alertDelaySeconds;

  @HiveField(3)
  final bool isVibrationEnabled;

  @HiveField(4)
  final bool isNotificationEnabled;

  @HiveField(5)
  final double forwardHeadSensitivity;

  @HiveField(6)
  final double? baselineNoseToShoulderRatio;

  @HiveField(7)
  final double? baselineNeckTilt;

  @HiveField(8)
  final String serverUrl;

  SettingsModel({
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

  factory SettingsModel.fromEntity(SettingsEntity entity) {
    return SettingsModel(
      neckThreshold: entity.neckThreshold,
      shoulderThreshold: entity.shoulderThreshold,
      alertDelaySeconds: entity.alertDelaySeconds,
      isVibrationEnabled: entity.isVibrationEnabled,
      isNotificationEnabled: entity.isNotificationEnabled,
      forwardHeadSensitivity: entity.forwardHeadSensitivity,
      baselineNoseToShoulderRatio: entity.baselineNoseToShoulderRatio,
      baselineNeckTilt: entity.baselineNeckTilt,
      serverUrl: entity.serverUrl,
    );
  }

  SettingsEntity toEntity() {
    return SettingsEntity(
      neckThreshold: neckThreshold,
      shoulderThreshold: shoulderThreshold,
      alertDelaySeconds: alertDelaySeconds,
      isVibrationEnabled: isVibrationEnabled,
      isNotificationEnabled: isNotificationEnabled,
      forwardHeadSensitivity: forwardHeadSensitivity,
      baselineNoseToShoulderRatio: baselineNoseToShoulderRatio,
      baselineNeckTilt: baselineNeckTilt,
      serverUrl: serverUrl,
    );
  }
}
