import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_colors.dart';
import '../../../core/constants/app_constants.dart';
import '../../../core/utils/alert_helper.dart';
import '../../providers/posture_provider.dart';
import '../../providers/settings_provider.dart';
import '../../widgets/app_logo.dart';
import '../../widgets/frame_stream_viewer.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({Key? key}) : super(key: key);

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final PageController _pageController = PageController();
  int _currentStep = 0;

  bool _isCameraInitialized = false;
  bool _isCalibratingSuccess = false;
  String _calibrationMessage = "Align your head and shoulders inside the frame";

  @override
  void dispose() {
    _disposeCamera();
    _pageController.dispose();
    super.dispose();
  }

  Future<void> _disposeCamera() async {
    // Notify server to stop camera when exiting calibration
    if (_isCameraInitialized) {
      await ref.read(postureProvider.notifier).setCalibrating(false);
    }
  }

  Future<void> _initCameraForCalibration() async {
    try {
      setState(() {
        _isCameraInitialized = true;
      });

      // Start posture calibration state via provider (this starts camera on server)
      await ref.read(postureProvider.notifier).setCalibrating(true);
    } catch (e) {
      setState(() {
        _calibrationMessage = "Failed to connect to posture server: $e";
      });
    }
  }

  Future<void> _requestPermissions() async {
    // Request Notifications
    await AlertHelper.init();
    await AlertHelper.requestPermissions();
    _nextStep();
  }

  void _nextStep() {
    if (_currentStep < 2) {
      setState(() {
        _currentStep++;
      });
      _pageController.animateToPage(
        _currentStep,
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );

      if (_currentStep == 2) {
        _initCameraForCalibration();
      }
    }
  }

  Future<void> _runCalibration() async {
    final success = await ref.read(postureProvider.notifier).captureCalibrationBaseline();
    if (success) {
      setState(() {
        _isCalibratingSuccess = true;
        _calibrationMessage = "Calibration complete! Baseline posture captured.";
      });
    } else {
      setState(() {
        _calibrationMessage = "Please align properly. No keypoints detected.";
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final postureState = ref.watch(postureProvider);
    final settingsState = ref.watch(settingsProvider);
    final serverUrl = settingsState.value?.serverUrl ?? AppConstants.pythonServerUrl;

    return Scaffold(
      body: SafeArea(
        child: PageView(
          controller: _pageController,
          physics: const NeverScrollableScrollPhysics(),
          children: [
            _buildWelcomeStep(),
            _buildPermissionStep(),
            _buildCalibrationStep(postureState, serverUrl),
          ],
        ),
      ),
    );
  }

  Widget _buildWelcomeStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const Spacer(),
          Center(
            child: const AppLogo(size: 120),
          ).animate().scale(delay: 200.ms, duration: 600.ms, curve: Curves.elasticOut),
          const SizedBox(height: 40),
          Text(
            'Meet AlignMate',
            style: Theme.of(context).textTheme.displayLarge?.copyWith(
                  fontSize: 32,
                  letterSpacing: -1,
                ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 300.ms),
          const SizedBox(height: 16),
          Text(
            'Your passive, wearable-free AI companion to monitor, detect, and improve sitting habits.',
            style: Theme.of(context).textTheme.bodyLarge?.copyWith(
                  color: AppColors.textSecondaryDark,
                ),
            textAlign: TextAlign.center,
          ).animate().fadeIn(delay: 500.ms),
          const Spacer(),
          ElevatedButton(
            onPressed: _nextStep,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Text('Start Setup', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ).animate().slideY(begin: 0.5, curve: Curves.easeOutQuad, duration: 500.ms),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPermissionStep() {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Permissions Needed',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 32),
          _buildPermissionTile(
            icon: Icons.camera_alt_rounded,
            title: 'Camera Access',
            subtitle: 'Used for real-time OpenCV posture tracking. Video data remains on your local server.',
          ),
          const SizedBox(height: 24),
          _buildPermissionTile(
            icon: Icons.notifications_active_rounded,
            title: 'Notifications & Vibration',
            subtitle: 'Enables AlignMate to alert you via haptics and alerts if you stay slouched for too long.',
          ),
          const Spacer(),
          ElevatedButton(
            onPressed: _requestPermissions,
            style: ElevatedButton.styleFrom(
              backgroundColor: AppColors.primary,
              foregroundColor: Colors.white,
              padding: const EdgeInsets.symmetric(vertical: 16),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(16),
              ),
              elevation: 0,
            ),
            child: const Text('Grant Permissions', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }

  Widget _buildPermissionTile({
    required IconData icon,
    required String title,
    required String subtitle,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceDark,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppColors.surfaceLightDark, width: 1),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.primary, size: 32),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 4),
                Text(subtitle, style: const TextStyle(color: AppColors.textSecondaryDark, fontSize: 13)),
              ],
            ),
          )
        ],
      ),
    );
  }

  Widget _buildCalibrationStep(PostureState postureState, String serverUrl) {
    return Padding(
      padding: const EdgeInsets.all(24.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            'Posture Calibration',
            style: Theme.of(context).textTheme.titleLarge?.copyWith(fontSize: 24),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Sit straight in your natural working position, look at the screen, and calibrate.',
            style: TextStyle(color: AppColors.textSecondaryDark, fontSize: 14),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 24),
          Expanded(
            child: Container(
              clipBehavior: Clip.antiAlias,
              decoration: BoxDecoration(
                color: Colors.black,
                borderRadius: BorderRadius.circular(24),
                border: Border.all(color: AppColors.surfaceLightDark, width: 2),
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  if (_isCameraInitialized && !_isCalibratingSuccess)
                    Center(
                      child: FrameStreamViewer(
                        serverUrl: serverUrl,
                        fit: BoxFit.contain,
                        errorBuilder: (context, error, stackTrace) {
                          return Center(
                            child: Padding(
                              padding: const EdgeInsets.all(16.0),
                              child: Column(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const Text(
                                    "Cannot connect to the posture server stream.\nMake sure 'server.py' is running and reachable.",
                                    style: TextStyle(color: Colors.white, fontSize: 14),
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
                  else if (_isCalibratingSuccess)
                    const Center(
                      child: Icon(Icons.check_circle_outline_rounded, color: AppColors.secondary, size: 80),
                    )
                  else
                    const Center(
                      child: CircularProgressIndicator(),
                    ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            _calibrationMessage,
            textAlign: TextAlign.center,
            style: TextStyle(
              color: _isCalibratingSuccess ? AppColors.secondary : Colors.white,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 24),
          if (!_isCalibratingSuccess)
            ElevatedButton(
              onPressed: _runCalibration,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.secondary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text('Capture Baseline', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            )
          else
            ElevatedButton(
              onPressed: () {
                Navigator.pushReplacementNamed(context, '/shell');
              },
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                elevation: 0,
              ),
              child: const Text('Go to Dashboard', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
            ),
          const SizedBox(height: 16),
        ],
      ),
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
                    await ref.read(postureProvider.notifier).setCalibrating(false);
                    await ref.read(postureProvider.notifier).setCalibrating(true);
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
