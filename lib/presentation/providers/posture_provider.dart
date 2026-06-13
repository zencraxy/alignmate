import 'dart:async';
import 'dart:convert';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:http/http.dart' as http;

import '../../core/constants/app_constants.dart';
import '../../core/utils/alert_helper.dart';
import '../../domain/entities/posture_session.dart';
import '../../platform/alignmate_channel/alignmate_channel.dart';
import 'data_providers.dart';
import 'settings_provider.dart';

class Keypoint {
  final int index;
  final String name;
  final double x; // Normalized [0, 1]
  final double y; // Normalized [0, 1]
  final double confidence;

  Keypoint({
    required this.index,
    required this.name,
    required this.x,
    required this.y,
    required this.confidence,
  });

  factory Keypoint.fromJson(Map<String, dynamic> json) {
    return Keypoint(
      index: json['index'] as int,
      name: json['name'] as String,
      x: (json['x'] as num).toDouble(),
      y: (json['y'] as num).toDouble(),
      confidence: (json['confidence'] as num).toDouble(),
    );
  }

  @override
  String toString() => '$name(x: ${x.toStringAsFixed(2)}, y: ${y.toStringAsFixed(2)}, conf: ${confidence.toStringAsFixed(2)})';
}

class PostureState {
  final bool isModelLoaded;
  final bool isTrackingActive;
  final bool isCalibrating;
  final List<Keypoint> keypoints;
  final bool isPostureGood;
  final String postureStatusMessage;
  final double currentNeckAngle;
  final double currentShoulderAngle;
  final double currentSlouchRatio;
  
  // Session Metrics
  final DateTime? sessionStartTime;
  final int totalDurationSeconds;
  final int goodPostureSeconds;
  final int badPostureSeconds;
  final double currentScore;

  // Warning metrics
  final int continuousBadSeconds;
  final bool isWarningActive;

  PostureState({
    required this.isModelLoaded,
    required this.isTrackingActive,
    required this.isCalibrating,
    required this.keypoints,
    required this.isPostureGood,
    required this.postureStatusMessage,
    required this.currentNeckAngle,
    required this.currentShoulderAngle,
    required this.currentSlouchRatio,
    this.sessionStartTime,
    required this.totalDurationSeconds,
    required this.goodPostureSeconds,
    required this.badPostureSeconds,
    required this.currentScore,
    required this.continuousBadSeconds,
    required this.isWarningActive,
  });

  factory PostureState.initial() {
    return PostureState(
      isModelLoaded: false,
      isTrackingActive: false,
      isCalibrating: false,
      keypoints: [],
      isPostureGood: true,
      postureStatusMessage: 'Initializing...',
      currentNeckAngle: 0.0,
      currentShoulderAngle: 0.0,
      currentSlouchRatio: 0.0,
      totalDurationSeconds: 0,
      goodPostureSeconds: 0,
      badPostureSeconds: 0,
      currentScore: 100.0,
      continuousBadSeconds: 0,
      isWarningActive: false,
    );
  }

  PostureState copyWith({
    bool? isModelLoaded,
    bool? isTrackingActive,
    bool? isCalibrating,
    List<Keypoint>? keypoints,
    bool? isPostureGood,
    String? postureStatusMessage,
    double? currentNeckAngle,
    double? currentShoulderAngle,
    double? currentSlouchRatio,
    DateTime? sessionStartTime,
    int? totalDurationSeconds,
    int? goodPostureSeconds,
    int? badPostureSeconds,
    double? currentScore,
    int? continuousBadSeconds,
    bool? isWarningActive,
  }) {
    return PostureState(
      isModelLoaded: isModelLoaded ?? this.isModelLoaded,
      isTrackingActive: isTrackingActive ?? this.isTrackingActive,
      isCalibrating: isCalibrating ?? this.isCalibrating,
      keypoints: keypoints ?? this.keypoints,
      isPostureGood: isPostureGood ?? this.isPostureGood,
      postureStatusMessage: postureStatusMessage ?? this.postureStatusMessage,
      currentNeckAngle: currentNeckAngle ?? this.currentNeckAngle,
      currentShoulderAngle: currentShoulderAngle ?? this.currentShoulderAngle,
      currentSlouchRatio: currentSlouchRatio ?? this.currentSlouchRatio,
      sessionStartTime: sessionStartTime ?? this.sessionStartTime,
      totalDurationSeconds: totalDurationSeconds ?? this.totalDurationSeconds,
      goodPostureSeconds: goodPostureSeconds ?? this.goodPostureSeconds,
      badPostureSeconds: badPostureSeconds ?? this.badPostureSeconds,
      currentScore: currentScore ?? this.currentScore,
      continuousBadSeconds: continuousBadSeconds ?? this.continuousBadSeconds,
      isWarningActive: isWarningActive ?? this.isWarningActive,
    );
  }
}

final postureProvider = StateNotifierProvider<PostureNotifier, PostureState>((ref) {
  return PostureNotifier(ref);
});

class PostureNotifier extends StateNotifier<PostureState> {
  final Ref _ref;
  
  Timer? _sessionTimer;
  Timer? _pollingTimer;
  DateTime? _lastAlertTime;
  bool _isRequestPending = false;

  PostureNotifier(this._ref) : super(PostureState.initial()) {
    _initModel();
  }

  Future<void> _initModel() async {
    state = state.copyWith(isModelLoaded: true, postureStatusMessage: 'Ready (Python backend)');
  }

  String _getServerUrl() {
    final settingsAsync = _ref.read(settingsProvider);
    final settings = settingsAsync.value;
    if (settings != null && settings.serverUrl.isNotEmpty) {
      return settings.serverUrl;
    }
    return AppConstants.pythonServerUrl;
  }

  /// Helper to notify Python server of camera start/stop
  Future<void> _controlServerCamera(bool start) async {
    try {
      final endpoint = start ? 'start' : 'stop';
      await http.get(Uri.parse('${_getServerUrl()}/$endpoint'));
    } catch (e) {
      print('Failed to control Python server camera: $e');
    }
  }

  /// Synchronizes current settings and baseline with the Python server
  Future<void> _syncSettingsWithServer() async {
    final settingsAsync = _ref.read(settingsProvider);
    final settings = settingsAsync.value;
    if (settings == null) return;

    try {
      await http.post(
        Uri.parse('${_getServerUrl()}/settings'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'neck_threshold': settings.neckThreshold,
          'shoulder_threshold': settings.shoulderThreshold,
          'forward_head_sensitivity': settings.forwardHeadSensitivity,
          'baseline_slouch_ratio': settings.baselineNoseToShoulderRatio,
        }),
      );
    } catch (e) {
      print('Failed to sync settings with Python server: $e');
    }
  }

  /// Start polling Python server `/status` endpoint at ~3 FPS (333ms intervals)
  void _startPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = Timer.periodic(const Duration(milliseconds: 333), (timer) {
      _pollServerStatus();
    });
  }

  void _stopPolling() {
    _pollingTimer?.cancel();
    _pollingTimer = null;
  }

  Future<void> _pollServerStatus() async {
    if (_isRequestPending) return;
    _isRequestPending = true;

    try {
      final response = await http.get(Uri.parse('${_getServerUrl()}/status'));
      if (response.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(response.body);
        
        final List<dynamic> kpsJson = data['keypoints'] ?? [];
        final List<Keypoint> parsedKeypoints = kpsJson
            .map((k) => Keypoint.fromJson(k as Map<String, dynamic>))
            .toList();

        state = state.copyWith(
          keypoints: parsedKeypoints,
          isPostureGood: data['is_posture_good'] ?? true,
          postureStatusMessage: data['posture_status_message'] ?? 'Unknown',
          currentNeckAngle: (data['current_neck_angle'] as num?)?.toDouble() ?? 0.0,
          currentShoulderAngle: (data['current_shoulder_angle'] as num?)?.toDouble() ?? 0.0,
          currentSlouchRatio: (data['current_slouch_ratio'] as num?)?.toDouble() ?? 0.0,
        );
      }
    } catch (e) {
      print('Status polling error: $e');
    } finally {
      _isRequestPending = false;
    }
  }

  /// Starts a posture tracking session.
  Future<void> startTracking() async {
    if (state.isTrackingActive) return;
    
    // Sync latest user settings to Python server
    await _syncSettingsWithServer();

    // Start camera stream on Python server
    await _controlServerCamera(true);

    // Start foreground service via platform channel
    AlignMateChannel.startBackgroundDetection();

    state = state.copyWith(
      isTrackingActive: true,
      sessionStartTime: DateTime.now(),
      totalDurationSeconds: 0,
      goodPostureSeconds: 0,
      badPostureSeconds: 0,
      continuousBadSeconds: 0,
      currentScore: 100.0,
      isPostureGood: true,
      postureStatusMessage: 'Posture session active',
    );

    // Setup 1-second interval metrics updates
    _sessionTimer = Timer.periodic(const Duration(seconds: 1), (timer) {
      _tickSession();
    });

    // Start polling status
    _startPolling();
  }

  /// Stops the current tracking session and persists data to Hive.
  Future<void> stopTracking() async {
    if (!state.isTrackingActive) return;

    _sessionTimer?.cancel();
    _sessionTimer = null;
    _stopPolling();

    // Stop camera stream on Python server
    await _controlServerCamera(false);
    
    // Stop foreground service
    AlignMateChannel.stopBackgroundDetection();

    final startTime = state.sessionStartTime ?? DateTime.now();
    final endTime = DateTime.now();
    final duration = state.totalDurationSeconds;
    
    if (duration >= 5) { // Only save sessions longer than 5 seconds
      final score = state.currentScore;
      final session = PostureSession(
        id: startTime.millisecondsSinceEpoch.toString(),
        startTime: startTime,
        endTime: endTime,
        durationSeconds: duration,
        goodPostureSeconds: state.goodPostureSeconds,
        badPostureSeconds: state.badPostureSeconds,
        postureScore: score,
      );

      // Save to Hive database via Usecase
      await _ref.read(saveSessionProvider).call(session);
      
      // Update streak count if the score was excellent (e.g. > 80% good posture)
      if (score >= 80.0) {
        final currentStreak = await _ref.read(getStreakProvider).call();
        await _ref.read(updateStreakProvider).call(currentStreak + 1);
      }
    }

    state = state.copyWith(
      isTrackingActive: false,
      keypoints: [],
      isPostureGood: true,
      continuousBadSeconds: 0,
      postureStatusMessage: 'Session saved',
    );
  }

  /// Core 1-second ticker executing posture status assessments and dispatching haptic warnings.
  void _tickSession() {
    if (!state.isTrackingActive) return;

    final settingsAsync = _ref.read(settingsProvider);
    final settings = settingsAsync.value;
    if (settings == null) return;

    final isGood = state.isPostureGood;
    final total = state.totalDurationSeconds + 1;
    final good = state.goodPostureSeconds + (isGood ? 1 : 0);
    final bad = state.badPostureSeconds + (!isGood ? 1 : 0);
    final score = (good / total) * 100.0;

    int continuousBad = state.continuousBadSeconds;
    bool isWarning = state.isWarningActive;

    if (!isGood) {
      continuousBad++;
      // If continuous bad posture matches alert threshold, trigger alerts
      if (continuousBad >= settings.alertDelaySeconds) {
        final now = DateTime.now();
        if (_lastAlertTime == null || now.difference(_lastAlertTime!) > const Duration(seconds: 8)) {
          _lastAlertTime = now;
          _triggerAlerts(settings.isVibrationEnabled, settings.isNotificationEnabled);
          isWarning = true;
        }
      }
    } else {
      continuousBad = 0;
      isWarning = false;
    }

    state = state.copyWith(
      totalDurationSeconds: total,
      goodPostureSeconds: good,
      badPostureSeconds: bad,
      currentScore: score,
      continuousBadSeconds: continuousBad,
      isWarningActive: isWarning,
    );
  }

  /// Triggers haptics via Platform Channel and schedules notifications.
  void _triggerAlerts(bool vibrationEnabled, bool notificationEnabled) {
    if (vibrationEnabled) {
      // Vibrate: wait 0ms, vibrate 400ms, wait 200ms, vibrate 400ms
      AlignMateChannel.triggerVibrationPattern([0, 400, 200, 400]);
    }
    if (notificationEnabled) {
      AlertHelper.showPostureWarning(
        title: 'Slouch Warning!',
        body: 'AlignMate detected bad sitting posture. Please sit straight.',
      );
    }
  }

  /// Triggers calibration mode.
  Future<void> setCalibrating(bool calibrating) async {
    state = state.copyWith(isCalibrating: calibrating);
    if (calibrating) {
      await _syncSettingsWithServer();
      await _controlServerCamera(true);
      _startPolling();
    } else {
      _stopPolling();
      await _controlServerCamera(false);
    }
  }

  /// Saves current posture metrics as the baseline "straight sitting" calibration coordinates.
  Future<bool> captureCalibrationBaseline() async {
    try {
      final response = await http.get(Uri.parse('${_getServerUrl()}/calibrate'));
      if (response.statusCode == 200) {
        final data = jsonDecode(response.body);
        final double ratio = (data['baseline_slouch_ratio'] as num).toDouble();
        final double neck = (data['baseline_neck_angle'] as num).toDouble();

        await _ref.read(settingsProvider.notifier).saveCalibration(ratio, neck);
        
        state = state.copyWith(isCalibrating: false);
        _stopPolling();
        await _controlServerCamera(false);
        return true;
      }
    } catch (e) {
      print('Calibration execution error: $e');
    }
    return false;
  }

  @override
  void dispose() {
    _sessionTimer?.cancel();
    _pollingTimer?.cancel();
    super.dispose();
  }
}
