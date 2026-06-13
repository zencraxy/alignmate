import '../repositories/posture_repository.dart';

class UpdateStreak {
  final PostureRepository _repository;

  UpdateStreak(this._repository);

  Future<void> call(int streak) async {
    return _repository.updateStreak(streak);
  }
}
