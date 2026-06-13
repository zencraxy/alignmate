import '../../domain/entities/posture_session.dart';
import '../../domain/entities/settings_entity.dart';
import '../../domain/repositories/posture_repository.dart';
import '../datasources/posture_local_datasource.dart';
import '../models/posture_session_model.dart';
import '../models/settings_model.dart';

class PostureRepositoryImpl implements PostureRepository {
  final PostureLocalDataSource _localDataSource;

  PostureRepositoryImpl(this._localDataSource);

  @override
  Future<List<PostureSession>> getSessions() async {
    final models = await _localDataSource.getSessions();
    return models.map((model) => model.toEntity()).toList();
  }

  @override
  Future<void> saveSession(PostureSession session) async {
    final model = PostureSessionModel.fromEntity(session);
    await _localDataSource.saveSession(model);
  }

  @override
  Future<SettingsEntity> getSettings() async {
    final model = await _localDataSource.getSettings();
    return model.toEntity();
  }

  @override
  Future<void> saveSettings(SettingsEntity settings) async {
    final model = SettingsModel.fromEntity(settings);
    await _localDataSource.saveSettings(model);
  }

  @override
  Future<int> getStreak() async {
    return await _localDataSource.getStreak();
  }

  @override
  Future<void> updateStreak(int streak) async {
    await _localDataSource.saveStreak(streak);
  }
}
