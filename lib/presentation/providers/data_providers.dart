import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/datasources/posture_local_datasource.dart';
import '../../data/repositories/posture_repository_impl.dart';
import '../../domain/repositories/posture_repository.dart';
import '../../domain/usecases/get_sessions.dart';
import '../../domain/usecases/get_settings.dart';
import '../../domain/usecases/get_streak.dart';
import '../../domain/usecases/save_session.dart';
import '../../domain/usecases/save_settings.dart';
import '../../domain/usecases/update_streak.dart';

// DataSource Provider
final postureLocalDataSourceProvider = Provider<PostureLocalDataSource>((ref) {
  return PostureLocalDataSourceImpl();
});

// Repository Provider
final postureRepositoryProvider = Provider<PostureRepository>((ref) {
  final localDataSource = ref.watch(postureLocalDataSourceProvider);
  return PostureRepositoryImpl(localDataSource);
});

// Use Case Providers
final saveSessionProvider = Provider<SaveSession>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return SaveSession(repository);
});

final getSessionsProvider = Provider<GetSessions>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return GetSessions(repository);
});

final getSettingsProvider = Provider<GetSettings>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return GetSettings(repository);
});

final saveSettingsProvider = Provider<SaveSettings>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return SaveSettings(repository);
});

final getStreakProvider = Provider<GetStreak>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return GetStreak(repository);
});

final updateStreakProvider = Provider<UpdateStreak>((ref) {
  final repository = ref.watch(postureRepositoryProvider);
  return UpdateStreak(repository);
});
