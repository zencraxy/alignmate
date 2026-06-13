import '../entities/posture_session.dart';
import '../entities/settings_entity.dart';

abstract class PostureRepository {
  Future<List<PostureSession>> getSessions();
  Future<void> saveSession(PostureSession session);
  Future<SettingsEntity> getSettings();
  Future<void> saveSettings(SettingsEntity settings);
  Future<int> getStreak();
  Future<void> updateStreak(int streak);
}
