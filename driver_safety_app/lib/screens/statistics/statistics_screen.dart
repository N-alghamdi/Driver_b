import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:fl_chart/fl_chart.dart';
import '../../services/detection_service.dart';
import '../../theme/app_theme.dart';

class StatisticsScreen extends StatefulWidget {
  const StatisticsScreen({super.key});

  @override
  State<StatisticsScreen> createState() => _StatisticsScreenState();
}

class _StatisticsScreenState extends State<StatisticsScreen> {
  int _selectedPeriodIndex = 1;

  final _periods = [
    {'label': 'Today', 'duration': const Duration(hours: 24)},
    {'label': 'Week', 'duration': const Duration(days: 7)},
    {'label': 'Month', 'duration': const Duration(days: 30)},
    {'label': 'All', 'duration': const Duration(days: 365)},
  ];

  Duration get _selectedDuration => _periods[_selectedPeriodIndex]['duration'] as Duration;

  static const _classColors = {
    'Safe Driving': AppColors.safe,
    'Mobile Use': AppColors.warning,
    'Drowsy': AppColors.danger,
  };

  @override
  Widget build(BuildContext context) {
    final ds = Provider.of<DetectionService>(context);
    final distribution = ds.fetchClassDistribution(_selectedDuration);
    final total = distribution.values.fold(0, (a, b) => a + b);
    final avgConf = ds.fetchAverageConfidence(_selectedDuration);
    final detections = ds.fetchDetectionsForPeriod(_selectedDuration);
    int safe_count = 0;
    double total_conf = 0.0;
    
    // calculating safe rate and average fast in one loop
    // so app dont slow down
    for (int i = 0; i < detections.length; i++) {
      if (detections[i].className == 'Safe Driving') {
        safe_count++;
      }
      
      total_conf = total_conf + detections[i].confidence;
    }
    
    final safeRate = total > 0 ? (safe_count / total * 100) : 0.0;
    final overallAvg = total > 0 ? (total_conf / total) : 0.0;

    String mostFrequent = 'N/A';
    
    if (distribution.isNotEmpty == true) {
      int maxCount = -1;
      
      for (String myKey in distribution.keys) {
        if (distribution[myKey]! > maxCount) {
          maxCount = distribution[myKey]!;
          mostFrequent = myKey;
        }
      }
    }

    int barDays;
    switch (_selectedPeriodIndex) {
      case 0: barDays = 1; break;
      case 1: barDays = 7; break;
      case 2: barDays = 14; break;
      default: barDays = 14;
    }

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          // custom scroll view lets us put many diffrent things in one scrollable page
          child: CustomScrollView(
            slivers: [
              // slivers are just parts of the page that scroll together
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: const Text('Statistics', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
              )),

              // Period selector
              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
                child: Container(
                  padding: const EdgeInsets.all(4),
                  decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(14)),
                  child: Row(children: List.generate(_periods.length, (index) {
                    final isSelected = index == _selectedPeriodIndex;
                    return Expanded(child: GestureDetector(
                      onTap: () => setState(() => _selectedPeriodIndex = index),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(vertical: 12),
                        decoration: BoxDecoration(gradient: isSelected ? AppColors.primaryGradient : null, borderRadius: BorderRadius.circular(11)),
                        child: Center(child: Text(
                          _periods[index]['label'] as String,
                          style: TextStyle(fontSize: 13, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400, color: isSelected ? Colors.white : AppColors.textHint),
                        )),
                      ),
                    ));
                  })),
                ),
              )),

              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: Container(
                  padding: const EdgeInsets.all(14),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.08), borderRadius: BorderRadius.circular(12), border: Border.all(color: AppColors.primary.withValues(alpha: 0.2))),
                  child: Row(children: [
                    const Icon(Icons.info_outline, color: AppColors.primaryLight, size: 18),
                    const SizedBox(width: 10),
                    Expanded(child: Text(
                      'Showing $total detections for ${_periods[_selectedPeriodIndex]['label']}',
                      style: const TextStyle(color: AppColors.primaryLight, fontSize: 12),
                    )),
                  ]),
                ),
              )),

              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: _buildPieChart(distribution, total),
              )),

              if (barDays > 1)
                SliverToBoxAdapter(child: Padding(
                  padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                  child: _createBarChartWidget(ds.fetchDailyDetectionCounts(barDays), barDays),
                )),

              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: _buildConfidenceCard(avgConf),
              )),

              SliverToBoxAdapter(child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                child: _buildSummary(total, safeRate, overallAvg, mostFrequent),
              )),

              const SliverToBoxAdapter(child: SizedBox(height: 100)),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPieChart(Map<String, int> distribution, int total) {
    // building the circle chart
    // doing it here so build function is not too big
    List<PieChartSectionData> pieSections = [];
    List<Widget> legendWidgets = [];
    
    for (String key in distribution.keys) {
      int count = distribution[key]!;
      final pct = (count / total) * 100;
      
      Color sectionColor = AppColors.textHint;
      if (_classColors.containsKey(key)) {
        sectionColor = _classColors[key]!;
      }
      
      pieSections.add(PieChartSectionData(
        value: count.toDouble(),
        color: sectionColor,
        radius: 50,
        title: '${pct.toStringAsFixed(0)}%',
        titleStyle: const TextStyle(fontSize: 11, fontWeight: FontWeight.w600, color: Colors.white),
      ));
      
      legendWidgets.add(Padding(
        padding: const EdgeInsets.only(bottom: 10),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          Container(width: 12, height: 12, decoration: BoxDecoration(color: sectionColor, borderRadius: BorderRadius.circular(3))),
          const SizedBox(width: 8),
          Text('$key ($count)', style: const TextStyle(fontSize: 12, color: AppColors.textSecondary)),
        ]),
      ));
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Detection Distribution', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 20),
        SizedBox(
          height: 200,
          child: total == 0
              ? const Center(child: Text('No data for this period', style: TextStyle(color: AppColors.textHint)))
              : Row(children: [
                  Expanded(child: PieChart(PieChartData(
                    sectionsSpace: 3, centerSpaceRadius: 40,
                    sections: pieSections,
                  ))),
                  const SizedBox(width: 16),
                  Column(mainAxisAlignment: MainAxisAlignment.center, crossAxisAlignment: CrossAxisAlignment.start, children: legendWidgets),
                ]),
        ),
      ]),
    );
  }

  Widget _createBarChartWidget(Map<int, int> dailyCounts, int days) {
    double maxY = 2.0;
    for (int count in dailyCounts.values) {
      if (count > maxY - 2) {
        maxY = count + 2.0;
      }
    }

    List<BarChartGroupData> groups = [];
    for (int i = 0; i < days; i++) {
      int count = 0;
      if (dailyCounts.containsKey(i)) {
        count = dailyCounts[i]!;
      }
      groups.add(BarChartGroupData(x: i, barRods: [
        BarChartRodData(toY: count.toDouble(), width: days > 7 ? 14 : 22, borderRadius: const BorderRadius.vertical(top: Radius.circular(6)),
          gradient: i == 0 ? AppColors.primaryGradient : const LinearGradient(colors: [Color(0xFF448AFF), Color(0xFF6C63FF)], begin: Alignment.bottomCenter, end: Alignment.topCenter)),
      ]));
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Daily Detections', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
        Text('Last $days days', style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
        const SizedBox(height: 20),
        SizedBox(
          height: 180,
          child: BarChart(BarChartData(
            maxY: maxY,
            barTouchData: BarTouchData(
              touchTooltipData: BarTouchTooltipData(
                getTooltipColor: (_) => AppColors.surfaceLight,
                tooltipRoundedRadius: 8,
                getTooltipItem: (group, gi, rod, ri) => BarTooltipItem('${rod.toY.toInt()} detections', const TextStyle(color: Colors.white, fontSize: 12)),
              ),
            ),
            gridData: FlGridData(show: true, drawVerticalLine: false, horizontalInterval: maxY > 4 ? maxY / 4 : 1, getDrawingHorizontalLine: (v) => FlLine(color: AppColors.surfaceLight, strokeWidth: 1)),
            borderData: FlBorderData(show: false),
            titlesData: FlTitlesData(
              topTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              rightTitles: const AxisTitles(sideTitles: SideTitles(showTitles: false)),
              leftTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, reservedSize: 30, getTitlesWidget: (v, _) => Text(v.toInt().toString(), style: const TextStyle(fontSize: 10, color: AppColors.textHint)))),
              bottomTitles: AxisTitles(sideTitles: SideTitles(showTitles: true, getTitlesWidget: (v, _) {
                final idx = v.toInt();
                if (idx == 0) return const Padding(padding: EdgeInsets.only(top: 8), child: Text('Today', style: TextStyle(fontSize: 9, color: AppColors.textHint)));
                if (idx < days) return Padding(padding: const EdgeInsets.only(top: 8), child: Text('${idx}d', style: const TextStyle(fontSize: 9, color: AppColors.textHint)));
                return const SizedBox.shrink();
              })),
            ),
            barGroups: groups,
          )),
        ),
      ]),
    );
  }

  Widget _buildConfidenceCard(Map<String, double> avgConf) {
    List<Widget> confWidgets = [];
    if (avgConf.isEmpty) {
      confWidgets.add(const Center(child: Text('No data', style: TextStyle(color: AppColors.textHint))));
    } else {
      for (String key in avgConf.keys) {
        double value = avgConf[key]!;
        Color color = AppColors.textHint;
        if (_classColors.containsKey(key)) {
          color = _classColors[key]!;
        }
        
        confWidgets.add(Padding(padding: const EdgeInsets.only(bottom: 14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
            Text(key, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary)),
            Text('${(value * 100).toStringAsFixed(1)}%', style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: color)),
          ]),
          const SizedBox(height: 6),
          // clipping the corners of the progress bar so it looks round
          ClipRRect(borderRadius: BorderRadius.circular(4), child: LinearProgressIndicator(value: value, backgroundColor: AppColors.surfaceLight, color: color, minHeight: 6)),
        ])));
      }
    }

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Avg Confidence by Class', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 18),
        ...confWidgets,
      ]),
    );
  }

  Widget _buildSummary(int total, double safeRate, double avgConf, String mostFrequent) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(color: AppColors.surface, borderRadius: BorderRadius.circular(20), border: Border.all(color: AppColors.surfaceLight)),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        const Text('Summary', style: TextStyle(fontSize: 16, fontWeight: FontWeight.w600, color: Colors.white)),
        const SizedBox(height: 16),
        _SummaryRow(icon: Icons.format_list_numbered, label: 'Total Detections', value: '$total', color: AppColors.primary),
        _SummaryRow(icon: Icons.verified_user_outlined, label: 'Safe Driving Rate', value: '${safeRate.toStringAsFixed(1)}%', color: AppColors.safe),
        _SummaryRow(icon: Icons.insights, label: 'Avg Confidence', value: '${(avgConf * 100).toStringAsFixed(1)}%', color: AppColors.accent),
        _SummaryRow(icon: Icons.star_outline, label: 'Most Frequent', value: mostFrequent, color: AppColors.warning, showDivider: false),
      ]),
    );
  }
}

class _SummaryRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;
  final Color color;
  final bool showDivider;

  const _SummaryRow({required this.icon, required this.label, required this.value, required this.color, this.showDivider = true});

  @override
  Widget build(BuildContext context) {
    return Column(children: [
      Padding(padding: const EdgeInsets.symmetric(vertical: 10), child: Row(children: [
        Container(width: 36, height: 36, decoration: BoxDecoration(color: color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)), child: Icon(icon, color: color, size: 18)),
        const SizedBox(width: 14),
        Expanded(child: Text(label, style: const TextStyle(fontSize: 13, color: AppColors.textSecondary))),
        Text(value, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
      ])),
      if (showDivider) Divider(color: AppColors.surfaceLight, height: 1),
    ]);
  }
}
