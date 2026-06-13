import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:fl_chart/fl_chart.dart';
import 'package:flutter_animate/flutter_animate.dart';

import '../../../core/constants/app_colors.dart';
import '../../../domain/entities/posture_session.dart';
import '../../providers/dashboard_providers.dart';
import '../../widgets/circular_score_ring.dart';

class DashboardScreen extends ConsumerWidget {
  const DashboardScreen({Key? key}) : super(key: key);

  String _formatDuration(int seconds) {
    if (seconds < 60) return '${seconds}s';
    final int minutes = seconds ~/ 60;
    final int remainingSeconds = seconds % 60;
    return '${minutes}m ${remainingSeconds}s';
  }

  String _formatDate(DateTime dateTime) {
    final now = DateTime.now();
    if (dateTime.year == now.year &&
        dateTime.month == now.month &&
        dateTime.day == now.day) {
      return 'Today, ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
    }
    return '${dateTime.day}/${dateTime.month} - ${dateTime.hour.toString().padLeft(2, '0')}:${dateTime.minute.toString().padLeft(2, '0')}';
  }

  List<FlSpot> _getChartSpots(List<PostureSession> sessions) {
    final spots = <FlSpot>[];
    final now = DateTime.now();
    for (int i = 6; i >= 0; i--) {
      final date = now.subtract(Duration(days: i));
      final daySessions = sessions.where((PostureSession s) =>
          s.startTime.year == date.year &&
          s.startTime.month == date.month &&
          s.startTime.day == date.day);
      if (daySessions.isEmpty) {
        // Default base spot for visual layout
        spots.add(FlSpot((6 - i).toDouble(), 0.0));
      } else {
        final totalScore = daySessions.fold<double>(0.0, (double sum, PostureSession s) => sum + s.postureScore);
        final avgScore = totalScore / daySessions.length;
        spots.add(FlSpot((6 - i).toDouble(), avgScore));
      }
    }
    return spots;
  }

  String _getXAxisLabel(double value) {
    final now = DateTime.now();
    final daysOfWeek = ['Mon', 'Tue', 'Wed', 'Thu', 'Fri', 'Sat', 'Sun'];
    final date = now.subtract(Duration(days: 6 - value.toInt()));
    return daysOfWeek[date.weekday - 1];
  }

  double _calculateTodayScore(List<PostureSession> sessions) {
    final now = DateTime.now();
    final todaySessions = sessions.where((PostureSession s) =>
        s.startTime.year == now.year &&
        s.startTime.month == now.month &&
        s.startTime.day == now.day);
    if (todaySessions.isEmpty) return 0.0;
    
    final sum = todaySessions.fold<double>(0.0, (double total, PostureSession s) => total + s.postureScore);
    return sum / todaySessions.length;
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final historyState = ref.watch(sessionsHistoryProvider);
    final streakState = ref.watch(streakProvider);

    return Scaffold(
      appBar: AppBar(
        title: const Text('AlignMate'),
        actions: [
          IconButton(
            icon: const Icon(Icons.refresh_rounded),
            onPressed: () {
              ref.read(sessionsHistoryProvider.notifier).refresh();
              ref.read(streakProvider.notifier).refresh();
            },
          )
        ],
      ),
      body: historyState.when(
        data: (sessions) {
          final todayScore = _calculateTodayScore(sessions);
          final streak = streakState.value ?? 0;
          final spots = _getChartSpots(sessions);

          return RefreshIndicator(
            onRefresh: () async {
              await ref.read(sessionsHistoryProvider.notifier).refresh();
              await ref.read(streakProvider.notifier).refresh();
            },
            child: ListView(
              physics: const AlwaysScrollableScrollPhysics(),
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 20),
              children: [
                // Score & Streak top cards
                Row(
                  children: [
                    Expanded(
                      flex: 6,
                      child: Card(
                        child: Padding(
                          padding: const EdgeInsets.all(16.0),
                          child: Column(
                            children: [
                              Text(
                                'Today\'s Average',
                                style: TextStyle(
                                  color: AppColors.textSecondaryDark,
                                  fontSize: 12,
                                  fontWeight: FontWeight.bold,
                                  letterSpacing: 0.5,
                                ),
                              ),
                              const SizedBox(height: 16),
                              CircularScoreRing(score: todayScore, size: 110, strokeWidth: 10),
                            ],
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      flex: 5,
                      child: Container(
                        height: 172,
                        child: Card(
                          child: Padding(
                            padding: const EdgeInsets.all(16.0),
                            child: Column(
                              mainAxisAlignment: MainAxisAlignment.center,
                              children: [
                                const Text(
                                  'Daily Streak',
                                  style: TextStyle(
                                    color: AppColors.textSecondaryDark,
                                    fontSize: 12,
                                    fontWeight: FontWeight.bold,
                                    letterSpacing: 0.5,
                                  ),
                                ),
                                const SizedBox(height: 12),
                                Icon(
                                  Icons.local_fire_department_rounded,
                                  color: streak > 0 ? AppColors.gold : AppColors.textMutedDark,
                                  size: 48,
                                ).animate(target: streak > 0 ? 1 : 0).scale(
                                      duration: 500.ms,
                                      curve: Curves.elasticOut,
                                    ).shake(hz: 3, curve: Curves.easeInOut),
                                const SizedBox(height: 8),
                                Text(
                                  '$streak Days',
                                  style: TextStyle(
                                    fontSize: 20,
                                    fontWeight: FontWeight.bold,
                                    color: streak > 0 ? AppColors.gold : AppColors.textSecondaryDark,
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: 20),

                // Chart Card
                Card(
                  child: Padding(
                    padding: const EdgeInsets.all(16.0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text(
                          'Weekly Trend',
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 24),
                        SizedBox(
                          height: 160,
                          child: LineChart(
                            LineChartData(
                              gridData: FlGridData(
                                show: true,
                                drawVerticalLine: false,
                                getDrawingHorizontalLine: (value) {
                                  return FlLine(
                                    color: AppColors.surfaceLightDark.withOpacity(0.1),
                                    strokeWidth: 1,
                                  );
                                },
                              ),
                              titlesData: FlTitlesData(
                                show: true,
                                rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
                                leftTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 25,
                                    getTitlesWidget: (value, meta) {
                                      return Text(
                                        '${value.toInt()}%',
                                        style: TextStyle(color: AppColors.textMutedDark, fontSize: 10),
                                      );
                                    },
                                    reservedSize: 32,
                                  ),
                                ),
                                bottomTitles: AxisTitles(
                                  sideTitles: SideTitles(
                                    showTitles: true,
                                    interval: 1,
                                    getTitlesWidget: (value, meta) {
                                      if (value < 0 || value > 6) return const SizedBox();
                                      return Padding(
                                        padding: const EdgeInsets.only(top: 8.0),
                                        child: Text(
                                          _getXAxisLabel(value),
                                          style: TextStyle(color: AppColors.textMutedDark, fontSize: 10),
                                        ),
                                      );
                                    },
                                  ),
                                ),
                              ),
                              borderData: FlBorderData(show: false),
                              minX: 0,
                              maxX: 6,
                              minY: 0,
                              maxY: 100,
                              lineBarsData: [
                                LineChartBarData(
                                  spots: spots,
                                  isCurved: true,
                                  gradient: const LinearGradient(
                                    colors: [AppColors.primary, AppColors.primaryLight],
                                  ),
                                  barWidth: 4,
                                  isStrokeCapRound: true,
                                  dotData: FlDotData(
                                    show: true,
                                    getDotPainter: (spot, percent, barData, index) =>
                                        FlDotCirclePainter(
                                      radius: 4,
                                      color: AppColors.primary,
                                      strokeWidth: 2,
                                      strokeColor: Colors.white,
                                    ),
                                  ),
                                  belowBarData: BarAreaData(
                                    show: true,
                                    gradient: LinearGradient(
                                      colors: [
                                        AppColors.primary.withOpacity(0.2),
                                        AppColors.primary.withOpacity(0.0),
                                      ],
                                      begin: Alignment.topCenter,
                                      end: Alignment.bottomCenter,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 20),

                // History Section
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text(
                      'Recent Sessions',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    if (sessions.isNotEmpty)
                      ElevatedButton.icon(
                        onPressed: () {
                          Navigator.pushNamed(context, '/camera');
                        },
                        icon: const Icon(Icons.add, size: 18),
                        label: const Text('New Session'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                        ),
                      ),
                  ],
                ),
                const SizedBox(height: 12),

                if (sessions.isEmpty)
                  Container(
                    padding: const EdgeInsets.symmetric(vertical: 40),
                    child: Column(
                      children: [
                        Icon(Icons.history_rounded, color: AppColors.textMutedDark, size: 48),
                        const SizedBox(height: 12),
                        const Text(
                          'No tracking sessions recorded yet',
                          style: TextStyle(color: AppColors.textSecondaryDark, fontWeight: FontWeight.w500),
                        ),
                        const SizedBox(height: 16),
                        ElevatedButton.icon(
                          onPressed: () {
                            Navigator.pushNamed(context, '/camera');
                          },
                          icon: const Icon(Icons.videocam_rounded),
                          label: const Text('Start First Session'),
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: Colors.white,
                            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
                          ),
                        ),
                      ],
                    ),
                  )
                else
                  ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: sessions.length,
                    separatorBuilder: (context, index) => const SizedBox(height: 10),
                    itemBuilder: (context, index) {
                      final session = sessions[index];
                      final scoreColor = session.postureScore >= 80.0
                          ? AppColors.secondary
                          : (session.postureScore >= 50.0
                              ? AppColors.warning
                              : AppColors.error);

                      return Card(
                        margin: EdgeInsets.zero,
                        child: ListTile(
                          contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                          leading: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: scoreColor.withOpacity(0.1),
                              shape: BoxShape.circle,
                            ),
                            child: Icon(
                              session.postureScore >= 80.0
                                  ? Icons.sentiment_very_satisfied_rounded
                                  : (session.postureScore >= 50.0
                                      ? Icons.sentiment_neutral_rounded
                                      : Icons.sentiment_very_dissatisfied_rounded),
                              color: scoreColor,
                            ),
                          ),
                          title: Text(
                            _formatDate(session.startTime),
                            style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 15),
                          ),
                          subtitle: Padding(
                            padding: const EdgeInsets.only(top: 4.0),
                            child: Text(
                              'Duration: ${_formatDuration(session.durationSeconds)}  •  Score: ${session.postureScore.toInt()}%',
                              style: TextStyle(color: AppColors.textMutedDark, fontSize: 13),
                            ),
                          ),
                          trailing: Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                            decoration: BoxDecoration(
                              color: scoreColor.withOpacity(0.15),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: Text(
                              '${session.postureScore.toInt()}%',
                              style: TextStyle(
                                color: scoreColor,
                                fontWeight: FontWeight.bold,
                                fontSize: 13,
                              ),
                            ),
                          ),
                        ),
                      );
                    },
                  ),
              ],
            ),
          );
        },
        loading: () => const Center(child: CircularProgressIndicator()),
        error: (err, stack) => Center(child: Text('Error: $err')),
      ),
    );
  }
}
