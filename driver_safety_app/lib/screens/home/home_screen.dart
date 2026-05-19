import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../services/auth_service.dart';
import '../../services/detection_service.dart';
import '../../theme/app_theme.dart';
import '../../models/detection_model.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _showNotifications(BuildContext context, DetectionService service) {
    showModalBottomSheet(
      context: context,
      backgroundColor: AppColors.surface,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(24)),
      ),
      builder: (_) {
        final alerts = service.recentAlerts;
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(width: 40, height: 4, decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(2))),
              const SizedBox(height: 16),
              Row(children: [
                const Icon(Icons.notifications, color: AppColors.warning, size: 22),
                const SizedBox(width: 10),
                const Text('Recent Alerts', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                const Spacer(),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
                  decoration: BoxDecoration(color: AppColors.danger.withValues(alpha: 0.15), borderRadius: BorderRadius.circular(8)),
                  child: Text('${alerts.length}', style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: AppColors.danger)),
                ),
              ]),
              const SizedBox(height: 14),
              SizedBox(
                height: 300,
                // if we have no alerts show empty text, else show the list of alerts
                child: alerts.isEmpty
                    ? const Center(child: Text('No alerts!', style: TextStyle(color: AppColors.textHint)))
                    : ListView.builder(
                        itemCount: alerts.length,
                        itemBuilder: (_, i) {
                          final a = alerts[i];
                          final color = a.className == 'Mobile Use' ? AppColors.warning : AppColors.danger;
                          final icon = a.className == 'Mobile Use' ? Icons.phone_android : Icons.bedtime_outlined;
                          return Container(
                            margin: const EdgeInsets.only(bottom: 8),
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(color: AppColors.surfaceLight, borderRadius: BorderRadius.circular(12)),
                            child: Row(children: [
                              Container(
                                width: 38, height: 38,
                                decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                                child: Icon(icon, color: color, size: 20),
                              ),
                              const SizedBox(width: 12),
                              Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                                Text(a.className, style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: Colors.white)),
                                Text(DateFormat('MMM dd, hh:mm a').format(a.timestamp), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                              ])),
                              Text(a.confidencePercent, style: TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: color)),
                            ]),
                          );
                        },
                      ),
              ),
            ],
          ),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = Provider.of<AuthService>(context);
    final ds = Provider.of<DetectionService>(context);

    return Scaffold(
      floatingActionButton: FloatingActionButton(
        backgroundColor: AppColors.primary,
        onPressed: () async {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Uploading data... please wait')));
          final docs = Detection.generateMockData(count: 60);
          for (var d in docs) {
            await FirebaseFirestore.instance.collection('detections').add({
              'userId': auth.userId,
              'className': d.className,
              'confidence': d.confidence,
              'timestamp': d.timestamp,
              'severity': d.severity,
              'durationSeconds': d.durationSeconds,
            });
          }
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Database Populated Successfully!')));
        },
        child: const Icon(Icons.cloud_upload, color: Colors.white),
      ),
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: RefreshIndicator(
            color: AppColors.primary,
            backgroundColor: AppColors.surface,
            onRefresh: () async {
              // pulling down screen refreshes firebase
              ds.fetchDetections();
              await Future.delayed(const Duration(milliseconds: 500));
            },
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                // Header
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                  child: Row(children: [
                    Container(
                      width: 48, height: 48,
                      decoration: BoxDecoration(gradient: AppColors.primaryGradient, borderRadius: BorderRadius.circular(16)),
                      child: Center(child: Text(auth.userName != null ? auth.userName![0].toUpperCase() : 'U', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white))),
                    ),
                    const SizedBox(width: 14),
                    // expanded makes this take up all the leftover space
                    Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                      const Text('Welcome back,', style: TextStyle(fontSize: 13, color: AppColors.textSecondary)),
                      Text(auth.userName != null ? auth.userName! : 'User', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w600, color: Colors.white)),
                    ])),
                    GestureDetector(
                      onTap: () => _showNotifications(context, ds),
                      child: Container(
                        width: 44, height: 44,
                        decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                        // stack lets us put the red dot on top of the bell
                        child: Stack(children: [
                          const Center(child: Icon(Icons.notifications_outlined, color: AppColors.textSecondary)),
                          // red dot if we have unread alert
                          if (ds.unreadAlertCount > 0) Positioned(
                            right: 10, top: 10,
                            child: Container(width: 10, height: 10, decoration: const BoxDecoration(color: AppColors.danger, shape: BoxShape.circle)),
                          ),
                        ]),
                      ),
                    ),
                  ]),
                )),



                // Today's Overview title
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 14),
                  child: const Text("Today's Overview", style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                )),

                // Stats grid
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24),
                  child: GridView.count(
                    crossAxisCount: 2, shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    crossAxisSpacing: 14, mainAxisSpacing: 14, childAspectRatio: 1.4,
                    children: [
                      // each stat card gets its value from detection service
                      _StatCard(title: 'Detections', subtitle: 'Total today', value: '${ds.countTotalDetectionsToday}', icon: Icons.radar, gradient: AppColors.primaryGradient),
                      _StatCard(title: 'Safe Rate', subtitle: 'Safe / Total × 100', value: '${ds.calculateSafeDrivingRateToday.toStringAsFixed(0)}%', icon: Icons.verified_user_outlined, gradient: AppColors.safeGradient),
                      _StatCard(title: 'Alerts', subtitle: 'Mobile + Drowsy', value: '${ds.countAlertsToday}', icon: Icons.warning_amber_rounded, gradient: AppColors.warningGradient),
                      _StatCard(title: 'Avg Confidence', subtitle: 'Mean ML score', value: '${(ds.calculateAvgConfidenceToday * 100).toStringAsFixed(0)}%', icon: Icons.insights, gradient: AppColors.dangerGradient),
                    ],
                  ),
                )),

                // Safety score
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 24, 24, 0),
                  child: _SafetyScoreCard(score: ds.safetyScore),
                )),

                // Recent detections title
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 28, 24, 14),
                  child: Text('Recent Detections', style: TextStyle(fontSize: 18, fontWeight: FontWeight.w600, color: Colors.white)),
                )),

                // Recent detection list
                SliverList(delegate: SliverChildBuilderDelegate(
                  (context, index) {
                    final detection = ds.recentDetections[index];
                    return Padding(
                      padding: EdgeInsets.fromLTRB(24, 0, 24, index == 4 ? 24 : 10),
                      child: _DetectionTile(detection: detection),
                    );
                  },
                  childCount: ds.recentDetections.length,
                )),

                const SliverToBoxAdapter(child: SizedBox(height: 24)),
              ],
            ),
          ),
        ),
      ),
    );
  }
}



// Stat Card
class _StatCard extends StatelessWidget {
  final String title;
  final String subtitle;
  final String value;
  final IconData icon;
  final LinearGradient gradient;

  const _StatCard({required this.title, required this.subtitle, required this.value, required this.icon, required this.gradient});

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(18), border: Border.all(color: AppColors.surfaceLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        ShaderMask(shaderCallback: (bounds) => gradient.createShader(bounds), child: Icon(icon, size: 28, color: Colors.white)),
        Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(value, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: Colors.white)),
          Text(title, style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          Text(subtitle, style: const TextStyle(fontSize: 10, color: AppColors.textHint)),
        ]),
      ]),
    );
  }
}

// Safety Score Card
class _SafetyScoreCard extends StatelessWidget {
  final double score;
  const _SafetyScoreCard({required this.score});

  Color get scoreColor {
    if (score >= 80) return AppColors.safe;
    if (score >= 50) return AppColors.warning;
    return AppColors.danger;
  }

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceLight)),
      child: Row(children: [
        SizedBox(width: 70, height: 70, child: Stack(children: [
          SizedBox(width: 70, height: 70, child: CircularProgressIndicator(value: score / 100, strokeWidth: 6, backgroundColor: AppColors.surfaceLight, color: scoreColor, strokeCap: StrokeCap.round)),
          Center(child: Text(score.toStringAsFixed(0), style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold, color: scoreColor))),
        ])),
        const SizedBox(width: 20),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          const Text('Safety Score', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 4),
          const Text('Based on your last 7 days of driving', style: TextStyle(fontSize: 12, color: AppColors.textSecondary)),
          const SizedBox(height: 8),
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: score / 100, backgroundColor: AppColors.surfaceLight, color: scoreColor, minHeight: 5)),
        ])),
      ]),
    );
  }
}

// Detection Tile
class _DetectionTile extends StatelessWidget {
  final Detection detection;
  const _DetectionTile({required this.detection});

  IconData get _icon {
    switch (detection.className) {
      case 'Safe Driving': return Icons.check_circle_outline;
      case 'Drowsy': return Icons.bedtime_outlined;
      case 'Mobile Use': return Icons.phone_android;
      default: return Icons.warning_amber_rounded;
    }
  }

  Color get _color {
    switch (detection.severity) {
      case 'safe': return AppColors.safe;
      case 'warning': return AppColors.warning;
      case 'danger': return AppColors.danger;
      default: return AppColors.textHint;
    }
  }

  @override
  Widget build(BuildContext context) {
    final dateFormat = DateFormat('MMM dd');
    final timeFormat = DateFormat('hh:mm:ss a');
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14), border: Border.all(color: AppColors.surfaceLight)),
      child: Row(children: [
        Container(
          width: 44, height: 44,
          decoration: BoxDecoration(color: _color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(12)),
          child: Icon(_icon, color: _color, size: 24),
        ),
        const SizedBox(width: 14),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(detection.className, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
          const SizedBox(height: 3),
          Text('${dateFormat.format(detection.timestamp)} · ${timeFormat.format(detection.timestamp)}', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
        ])),
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
          decoration: BoxDecoration(color: _color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
          child: Text(detection.confidencePercent, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _color)),
        ),
      ]),
    );
  }
}
