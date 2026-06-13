import '../entities/posture_session.dart';
import '../repositories/posture_repository.dart';

class SaveSession {
  final PostureRepository _repository;

  SaveSession(this._repository);

  Future<void> call(PostureSession session) async {
    return _repository.saveSession(session);
  }
}
