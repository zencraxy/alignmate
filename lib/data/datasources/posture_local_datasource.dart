import 'package:hive/hive.dart';
import '../../core/constants/app_constants.dart';
import '../models/posture_session_model.dart';
import '../models/settings_model.dart';

abstract class PostureLocalDataSource {
  Future<List<PostureSessionModel>> getSessions();
  Future<void> saveSession(PostureSessionModel session);
  Future<SettingsModel> getSettings();
  Future<void> saveSettings(SettingsModel settings);
  Future<int> getStreak();
  Future<void> saveStreak(int streak);
}

class PostureLocalDataSourceImpl implements PostureLocalDataSource {
  Future<Box<PostureSessionModel>> _openSessionsBox() async {
    return await Hive.openBox<PostureSessionModel>(AppConstants.sessionsBox);
  }

  Future<Box> _openSettingsBox() async {
    return await Hive.openBox(AppConstants.settingsBox);
  }

  @override
  Future<List<PostureSessionModel>> getSessions() async {
    final box = await _openSessionsBox();
    return box.values.toList();
  }

  @override
  Future<void> saveSession(PostureSessionModel session) async {
    final box = await _openSessionsBox();
    await box.put(session.id, session);
  }

  @override
  Future<SettingsModel> getSettings() async {
    final box = await _openSettingsBox();
    final data = box.get('user_settings');
    if (data != null && data is SettingsModel) {
      return data;
    }
    
    // Return default settings if none exist
    return SettingsModel(
      neckThreshold: AppConstants.defaultNeckThreshold,
      shoulderThreshold: AppConstants.defaultShoulderThreshold,
      alertDelaySeconds: AppConstants.defaultAlertDelaySeconds,
      isVibrationEnabled: true,
      isNotificationEnabled: true,
      forwardHeadSensitivity: 0.15, // 15% decrease
      serverUrl: AppConstants.pythonServerUrl,
    );
  }

  @override
  Future<void> saveSettings(SettingsModel settings) async {
    final box = await _openSettingsBox();
    await box.put('user_settings', settings);
  }

  @override
  Future<int> getStreak() async {
    final box = await _openSettingsBox();
    return box.get('streak_count', defaultValue: 0) as int;
  }

  @override
  Future<void> saveStreak(int streak) async {
    final box = await _openSettingsBox();
    await box.put('streak_count', streak);
  }
}
