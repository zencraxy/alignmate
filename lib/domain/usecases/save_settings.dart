import '../entities/settings_entity.dart';
import '../repositories/posture_repository.dart';

class SaveSettings {
  final PostureRepository _repository;

  SaveSettings(this._repository);

  Future<void> call(SettingsEntity settings) async {
    return _repository.saveSettings(settings);
  }
}
