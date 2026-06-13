import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../core/constants/app_constants.dart';
import '../../domain/entities/settings_entity.dart';
import 'data_providers.dart';

final settingsProvider = StateNotifierProvider<SettingsNotifier, AsyncValue<SettingsEntity>>((ref) {
  return SettingsNotifier(ref);
});

class SettingsNotifier extends StateNotifier<AsyncValue<SettingsEntity>> {
  final Ref _ref;

  SettingsNotifier(this._ref) : super(const AsyncLoading()) {
    loadSettings();
  }

  Future<void> loadSettings() async {
    state = const AsyncLoading();
    try {
      final settings = await _ref.read(getSettingsProvider).call();
      state = AsyncValue.data(settings);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> updateSettings({
    double? neckThreshold,
    double? shoulderThreshold,
    int? alertDelaySeconds,
    bool? isVibrationEnabled,
    bool? isNotificationEnabled,
    double? forwardHeadSensitivity,
    String? serverUrl,
  }) async {
    final currentData = state.value ?? SettingsEntity(
      neckThreshold: AppConstants.defaultNeckThreshold,
      shoulderThreshold: AppConstants.defaultShoulderThreshold,
      alertDelaySeconds: AppConstants.defaultAlertDelaySeconds,
      isVibrationEnabled: true,
      isNotificationEnabled: true,
      forwardHeadSensitivity: 0.15,
      serverUrl: AppConstants.pythonServerUrl,
    );

    final updated = currentData.copyWith(
      neckThreshold: neckThreshold,
      shoulderThreshold: shoulderThreshold,
      alertDelaySeconds: alertDelaySeconds,
      isVibrationEnabled: isVibrationEnabled,
      isNotificationEnabled: isNotificationEnabled,
      forwardHeadSensitivity: forwardHeadSensitivity,
      serverUrl: serverUrl,
    );

    state = AsyncValue.data(updated);
    try {
      await _ref.read(saveSettingsProvider).call(updated);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }

  Future<void> saveCalibration(double ratio, double neckTilt) async {
    final currentData = state.value ?? SettingsEntity(
      neckThreshold: AppConstants.defaultNeckThreshold,
      shoulderThreshold: AppConstants.defaultShoulderThreshold,
      alertDelaySeconds: AppConstants.defaultAlertDelaySeconds,
      isVibrationEnabled: true,
      isNotificationEnabled: true,
      forwardHeadSensitivity: 0.15,
      serverUrl: AppConstants.pythonServerUrl,
    );

    final updated = currentData.copyWith(
      baselineNoseToShoulderRatio: ratio,
      baselineNeckTilt: neckTilt,
    );

    state = AsyncValue.data(updated);
    try {
      await _ref.read(saveSettingsProvider).call(updated);
    } catch (e, stack) {
      state = AsyncValue.error(e, stack);
    }
  }
}
