import '../entities/posture_session.dart';
import '../repositories/posture_repository.dart';

class GetSessions {
  final PostureRepository _repository;

  GetSessions(this._repository);

  Future<List<PostureSession>> call() async {
    return _repository.getSessions();
  }
}
