import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../providers/posture_provider.dart';
import '../../providers/dashboard_providers.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/frame_stream_viewer.dart';

class CameraScreen extends ConsumerStatefulWidget {
  const CameraScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<CameraScreen> createState() => _CameraScreenState();
}

class _CameraScreenState extends ConsumerState<CameraScreen> {
  bool _isCameraInitialized = false;
  String _errorMessage = "";

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  @override
  void dispose() {
    super.dispose();
  }

  Future<void> _initCamera() async {
    try {
      setState(() {
        _isCameraInitialized = true;
      });

      // Start posture tracking session via provider (this starts camera on server)
      await ref.read(postureProvider.notifier).startTracking();
    } catch (e) {
      setState(() {
        _errorMessage = "Connection to posture server failed: $e";
      });
    }
  }

  String _formatDuration(int totalSeconds) {
    final int minutes = totalSeconds ~/ 60;
    final int seconds = totalSeconds % 60;
    return '${minutes.toString().padLeft(2, '0')}:${seconds.toString().padLeft(2, '0')}';
  }

  Future<void> _stopSession() async {
    // Show saving indicator loader
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (context) => const Center(
        child: CircularProgressIndicator(),
      ),
    );

    // Stop tracking session (this stops camera on server)
    await ref.read(postureProvider.notifier).stopTracking();
    
    // Refresh history
    ref.read(sessionsHistoryProvider.notifier).refresh();
    ref.read(streakProvider.notifier).refresh();

    if (mounted) {
      Navigator.pop(context); // Close saving loader
      Navigator.pop(context); // Exit camera screen
    }
  }

  @override
  Widget build(BuildContext context) {
    final postureState = ref.watch(postureProvider);
    final settingsState = ref.watch(settingsProvider);
    final serverUrl = settingsState.value?.serverUrl ?? AppConstants.pythonServerUrl;
    final statusColor = postureState.isPostureGood ? AppColors.secondary : AppColors.error;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Camera feed preview from Python server frame polling stream
          if (_isCameraInitialized && _errorMessage.isEmpty)
            Center(
              child: FrameStreamViewer(
                serverUrl: serverUrl,
                fit: BoxFit.contain,
                errorBuilder: (context, error, stackTrace) {
                  return Center(
                    child: Padding(
                      padding: const EdgeInsets.all(24.0),
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Text(
                            "Cannot connect to the posture server stream.\nMake sure 'server.py' is running and reachable.",
                            style: TextStyle(color: Colors.white, fontSize: 16),
                            textAlign: TextAlign.center,
                          ),
                          const SizedBox(height: 16),
                          ElevatedButton.icon(
                            onPressed: () => _showServerUrlDialog(context, ref, serverUrl),
                            icon: const Icon(Icons.settings, size: 18),
                            label: const Text("Configure IP / Port"),
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: Colors.white,
                              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  );
                },
              ),
            )
          else if (_errorMessage.isNotEmpty)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(24.0),
                child: Text(
                  _errorMessage,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                  textAlign: TextAlign.center,
                ),
              ),
            )
          else
            const Center(
              child: CircularProgressIndicator(color: AppColors.primary),
            ),

          // HUD UI Overlay
          SafeArea(
            child: Column(
              children: [
                // Top control bar
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                  child: Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      IconButton(
                        style: IconButton.styleFrom(
                          backgroundColor: Colors.black54,
                          padding: const EdgeInsets.all(12),
                        ),
                        icon: const Icon(Icons.arrow_back_rounded, color: Colors.white),
                        onPressed: _stopSession,
                      ),
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          color: Colors.black54,
                          borderRadius: BorderRadius.circular(20),
                        ),
                        child: Row(
                          children: [
                            const Icon(Icons.timer_outlined, color: Colors.white, size: 18),
                            const SizedBox(width: 6),
                            Text(
                              _formatDuration(postureState.totalDurationSeconds),
                              style: const TextStyle(
                                color: Colors.white,
                                fontWeight: FontWeight.bold,
                                fontSize: 15,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                
                const Spacer(),

                // Real-time metrics dashboard
                if (postureState.isTrackingActive)
                  Container(
                    margin: const EdgeInsets.symmetric(horizontal: 16.0, vertical: 8.0),
                    padding: const EdgeInsets.all(12.0),
                    decoration: BoxDecoration(
                      color: Colors.black.withOpacity(0.7),
                      borderRadius: BorderRadius.circular(16),
                      border: Border.all(color: AppColors.surfaceLightDark.withOpacity(0.3), width: 1),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.spaceAround,
                      children: [
                        _buildMetricCol('Neck Angle', '${postureState.currentNeckAngle.toInt()}°'),
                        _buildDivider(),
                        _buildMetricCol('Shoulder', '${postureState.currentShoulderAngle.toInt()}°'),
                        _buildDivider(),
                        _buildMetricCol('Session Score', '${postureState.currentScore.toInt()}%'),
                      ],
                    ),
                  ),

                // Dynamic alert bar status indicator
                Container(
                  width: double.infinity,
                  margin: const EdgeInsets.all(16),
                  padding: const EdgeInsets.symmetric(vertical: 16, horizontal: 24),
                  decoration: BoxDecoration(
                    color: statusColor.withOpacity(0.9),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [
                      BoxShadow(
                        color: statusColor.withOpacity(0.3),
                        blurRadius: 16,
                        offset: const Offset(0, 4),
                      )
                    ],
                  ),
                  child: Column(
                    children: [
                      Text(
                        postureState.postureStatusMessage,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 18,
                          fontWeight: FontWeight.bold,
                          letterSpacing: 0.5,
                        ),
                        textAlign: TextAlign.center,
                      ),
                      
                      // Continuous bad posture alert countdown
                      if (!postureState.isPostureGood && postureState.continuousBadSeconds > 0)
                        Padding(
                          padding: const EdgeInsets.only(top: 4.0),
                          child: Text(
                            'Alerting in ${5 - postureState.continuousBadSeconds}s...',
                            style: const TextStyle(
                              color: Colors.white70,
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                        ),
                    ],
                  ),
                ),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildDivider() {
    return Container(
      width: 1,
      height: 32,
      color: Colors.white24,
    );
  }

  Widget _buildMetricCol(String label, String value) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          label,
          style: const TextStyle(color: Colors.white60, fontSize: 11, fontWeight: FontWeight.w500),
        ),
        const SizedBox(height: 4),
        Text(
          value,
          style: const TextStyle(color: Colors.white, fontSize: 16, fontWeight: FontWeight.bold),
        ),
      ],
    );
  }

  void _showServerUrlDialog(BuildContext context, WidgetRef ref, String currentUrl) {
    final controller = TextEditingController(text: currentUrl);
    showDialog(
      context: context,
      builder: (context) {
        return AlertDialog(
          title: const Text('Configure Posture Server URL'),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              TextField(
                controller: controller,
                decoration: const InputDecoration(
                  labelText: 'Server URL',
                  hintText: 'e.g. http://192.168.1.15:5000',
                  border: OutlineInputBorder(),
                ),
              ),
              const SizedBox(height: 12),
              const Text(
                '• PC Testing: http://localhost:5000\n'
                '• Android Emulator: http://10.0.2.2:5000\n'
                '• Physical Mobile Device: Use your PC\'s local IP address (e.g. http://192.168.1.100:5000)\n\n'
                'Make sure server.py is running on this address.',
                style: TextStyle(fontSize: 12, color: Colors.grey, height: 1.4),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(context),
              child: const Text('Cancel'),
            ),
            ElevatedButton(
              onPressed: () async {
                final url = controller.text.trim();
                if (url.isNotEmpty) {
                  await ref.read(settingsProvider.notifier).updateSettings(serverUrl: url);
                  if (_isCameraInitialized) {
                    await ref.read(postureProvider.notifier).stopTracking();
                    await ref.read(postureProvider.notifier).startTracking();
                  }
                }
                if (mounted) Navigator.pop(context);
              },
              child: const Text('Save & Reconnect'),
            ),
          ],
        );
      },
    );
  }
}
