import '../entities/settings_entity.dart';
import '../repositories/posture_repository.dart';

class GetSettings {
  final PostureRepository _repository;

  GetSettings(this._repository);

  Future<SettingsEntity> call() async {
    return _repository.getSettings();
  }
}
