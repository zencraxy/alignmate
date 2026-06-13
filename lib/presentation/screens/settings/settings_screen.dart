import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../../core/constants/app_colors.dart';
import '../../providers/settings_provider.dart';

class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settingsState = ref.watch(settingsProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Settings'),
      ),
      body: settingsState.when(
        data: (settings) {
          return ListView(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 24),
            children: [
              _buildSectionTitle('Server Connection'),
              const SizedBox(height: 8),
              _buildCard([
                ListTile(
                  title: const Text('Server URL'),
                  subtitle: Text(
                    settings.serverUrl,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  trailing: const Icon(Icons.edit_rounded, color: AppColors.primary),
                  onTap: () => _showServerUrlDialog(context, ref, settings.serverUrl),
                ),
              ]),
              const SizedBox(height: 24),

              _buildSectionTitle('Alert Preferences'),
              const SizedBox(height: 8),
              _buildCard([
                SwitchListTile(
                  title: const Text('Vibration Alerts'),
                  subtitle: const Text('Vibrate when posture is bad'),
                  activeColor: AppColors.primary,
                  value: settings.isVibrationEnabled,
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(isVibrationEnabled: val);
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                SwitchListTile(
                  title: const Text('System Notifications'),
                  subtitle: const Text('Show warning banners on alert'),
                  activeColor: AppColors.primary,
                  value: settings.isNotificationEnabled,
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(isNotificationEnabled: val);
                  },
                ),
              ]),
              const SizedBox(height: 24),
              
              _buildSectionTitle('Sensitivity Thresholds'),
              const SizedBox(height: 8),
              _buildCard([
                _buildSliderTile(
                  title: 'Neck Tilt Angle',
                  subtitle: '${settings.neckThreshold.toInt()}° limit from vertical',
                  min: 5.0,
                  max: 30.0,
                  value: settings.neckThreshold,
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(neckThreshold: val);
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _buildSliderTile(
                  title: 'Shoulder Asymmetry',
                  subtitle: '${settings.shoulderThreshold.toInt()}° limit from horizontal',
                  min: 5.0,
                  max: 20.0,
                  value: settings.shoulderThreshold,
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(shoulderThreshold: val);
                  },
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                _buildSliderTile(
                  title: 'Slouch Sensitivity',
                  subtitle: '${(settings.forwardHeadSensitivity * 100).toInt()}% slouch offset',
                  min: 0.05,
                  max: 0.30,
                  value: settings.forwardHeadSensitivity,
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(forwardHeadSensitivity: val);
                  },
                ),
              ]),
              const SizedBox(height: 24),

              _buildSectionTitle('Alert Delay'),
              const SizedBox(height: 8),
              _buildCard([
                _buildSliderTile(
                  title: 'Delay Period',
                  subtitle: 'Triggers alert after ${settings.alertDelaySeconds}s of slouching',
                  min: 2.0,
                  max: 15.0,
                  value: settings.alertDelaySeconds.toDouble(),
                  onChanged: (val) {
                    ref.read(settingsProvider.notifier).updateSettings(alertDelaySeconds: val.toInt());
                  },
                ),
              ]),
              const SizedBox(height: 32),
              
              // App calibration diagnostic summary
              if (settings.baselineNoseToShoulderRatio != null)
                Center(
                  child: Text(
                    'Calibration Baseline Ratio: ${settings.baselineNoseToShoulderRatio!.toStringAsFixed(2)}',
                    style: TextStyle(color: AppColors.textMutedDark, fontSize: 12),
                  ),
                ),
            ],
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error loading settings: $err')),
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
              onPressed: () {
                final url = controller.text.trim();
                if (url.isNotEmpty) {
                  ref.read(settingsProvider.notifier).updateSettings(serverUrl: url);
                }
                Navigator.pop(context);
              },
              child: const Text('Save'),
            ),
          ],
        );
      },
    );
  }

  Widget _buildSectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 8, bottom: 4),
      child: Text(
        title.toUpperCase(),
        style: const TextStyle(
          color: AppColors.primary,
          fontSize: 12,
          fontWeight: FontWeight.bold,
          letterSpacing: 1.0,
        ),
      ),
    );
  }

  Widget _buildCard(List<Widget> children) {
    return Card(
      child: Column(
        children: children,
      ),
    );
  }

  Widget _buildSliderTile({
    required String title,
    required String subtitle,
    required double min,
    required double max,
    required double value,
    required ValueChanged<double> onChanged,
  }) {
    return Padding(
      padding: const EdgeInsets.all(16.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(title, style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
              Text(
                subtitle,
                style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w500, fontSize: 13),
              ),
            ],
          ),
          const SizedBox(height: 8),
          SliderTheme(
            data: SliderThemeData(
              trackHeight: 4,
              activeTrackColor: AppColors.primary,
              inactiveTrackColor: AppColors.surfaceLightDark,
              thumbColor: AppColors.primary,
              overlayColor: AppColors.primary.withOpacity(0.12),
            ),
            child: Slider(
              min: min,
              max: max,
              value: value,
              onChanged: onChanged,
            ),
          ),
        ],
      ),
    );
  }
}
