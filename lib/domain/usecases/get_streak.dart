import '../repositories/posture_repository.dart';

class GetStreak {
  final PostureRepository _repository;

  GetStreak(this._repository);

  Future<int> call() async {
    return _repository.getStreak();
  }
}
