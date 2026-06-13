class PostureSession {
  final String id;
  final DateTime startTime;
  final DateTime endTime;
  final int durationSeconds;
  final int goodPostureSeconds;
  final int badPostureSeconds;
  final double postureScore; // Computed as: (goodPostureSeconds / durationSeconds) * 100

  const PostureSession({
    required this.id,
    required this.startTime,
    required this.endTime,
    required this.durationSeconds,
    required this.goodPostureSeconds,
    required this.badPostureSeconds,
    required this.postureScore,
  });
}
