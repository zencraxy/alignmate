import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../domain/entities/posture_session.dart';
import 'data_providers.dart';

final sessionsHistoryProvider = StateNotifierProvider<SessionsHistoryNotifier, AsyncValue<List<PostureSession>>>((ref) {
  return SessionsHistoryNotifier(ref);
});

class SessionsHistoryNotifier extends StateNotifier<AsyncValue<List<PostureSession>>> {
  final Ref _ref;

  SessionsHistoryNotifier(this._ref) : super(const AsyncLoading()) {
    refresh();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    try {
      final list = await _ref.read(getSessionsProvider).call();
      // Sort sessions by date descending (newest first)
      list.sort((a, b) => b.startTime.compareTo(a.startTime));
      state = AsyncValue.data(list);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}

final streakProvider = StateNotifierProvider<StreakNotifier, AsyncValue<int>>((ref) {
  return StreakNotifier(ref);
});

class StreakNotifier extends StateNotifier<AsyncValue<int>> {
  final Ref _ref;

  StreakNotifier(this._ref) : super(const AsyncLoading()) {
    refresh();
  }

  Future<void> refresh() async {
    state = const AsyncLoading();
    try {
      final streak = await _ref.read(getStreakProvider).call();
      state = AsyncValue.data(streak);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> incrementStreak() async {
    final current = state.value ?? 0;
    final next = current + 1;
    state = AsyncValue.data(next);
    await _ref.read(updateStreakProvider).call(next);
  }

  Future<void> resetStreak() async {
    state = const AsyncValue.data(0);
    await _ref.read(updateStreakProvider).call(0);
  }
}
