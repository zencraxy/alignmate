import 'package:hive/hive.dart';
import '../../domain/entities/posture_session.dart';

part 'posture_session_model.g.dart';

@HiveType(typeId: 0)
class PostureSessionModel extends HiveObject {
  @HiveField(0)
  final String id;

  @HiveField(1)
  final DateTime startTime;

  @HiveField(2)
  final DateTime endTime;

  @HiveField(3)
  final int durationSeconds;

  @HiveField(4)
  final int goodPostureSeconds;

  @HiveField(5)
  final int badPostureSeconds;

  @HiveField(6)
  final double postureScore;

  PostureSessionModel({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.goodPostureSeconds,
    required this.badPostureSeconds,
    required this.postureScore,
  });

  factory PostureSessionModel.fromEntity(PostureSession entity) {
    return PostureSessionModel(
      id: entity.id,
      startTime: entity.startTime,
      endTime: entity.endTime,
      durationSeconds: entity.durationSeconds,
      goodPostureSeconds: entity.goodPostureSeconds,
      badPostureSeconds: entity.badPostureSeconds,
      postureScore: entity.postureScore,
    );
  }

  PostureSession toEntity() {
    return PostureSession(
      id: id,
      startTime: startTime,
      endTime: endTime,
      durationSeconds: durationSeconds,
      goodPostureSeconds: goodPostureSeconds,
      badPostureSeconds: badPostureSeconds,
      postureScore: postureScore,
    );
  }
}
