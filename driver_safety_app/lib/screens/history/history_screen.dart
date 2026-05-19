import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:intl/intl.dart';
import '../../models/detection_model.dart';
import '../../services/detection_service.dart';
import '../../theme/app_theme.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});

  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String _filterClass = 'All';
  final String _searchQuery = '';
  final _searchController = TextEditingController();

  final _classFilters = ['All', 'Safe Driving', 'Mobile Use', 'Drowsy'];

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  List<Detection> _filtersApply(List<Detection> detections) {
    // this is our search algorithm. looping all and skip if not match
    // we keep it if it match category and search text
    List<Detection> final_result = [];
    
    for (int i = 0; i < detections.length; i++) {
      Detection current_d = detections[i];
      
      // Check class filter
      if (_filterClass != 'All' && current_d.className != _filterClass) {
        continue;
      }
      
      // Check search query (if any)
      if (_searchQuery.isNotEmpty == true) {
        final my_query = _searchQuery.toLowerCase();
        bool matchesClass = current_d.className.toLowerCase().contains(my_query);
        bool matchesConf = current_d.confidencePercent.toLowerCase().contains(my_query);
        
        if (matchesClass == false && matchesConf == false) {
          continue;
        }
      }
      
      final_result.add(current_d);
    }
    
    return final_result;
  }

  @override
  Widget build(BuildContext context) {
    final ds = Provider.of<DetectionService>(context);
    final filtered = _filtersApply(ds.allDetections);

    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(gradient: AppColors.backgroundGradient),
        child: SafeArea(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(24, 20, 24, 0),
              // row puts the title and the record count next to each other
              child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
                const Text('History', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Colors.white)),
                Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(color: AppColors.primary.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(10)),
                  child: Text('${filtered.length} records', style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600, color: AppColors.primary)),
                ),
              ]),
            ),


            // sized box gives the list of filters a fixed height so it dont crash
            SizedBox(
              height: 60,
              child: ListView.builder(
                scrollDirection: Axis.horizontal,
                padding: const EdgeInsets.fromLTRB(24, 14, 24, 0),
                itemCount: _classFilters.length,
                itemBuilder: (context, index) {
                  final filter = _classFilters[index];
                  final isSelected = filter == _filterClass;
                  return Padding(
                    padding: const EdgeInsets.only(right: 8),
                    child: GestureDetector(
                      onTap: () => setState(() => _filterClass = filter),
                      child: AnimatedContainer(
                        duration: const Duration(milliseconds: 200),
                        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                        decoration: BoxDecoration(
                          gradient: isSelected ? AppColors.primaryGradient : null,
                          color: isSelected ? null : AppColors.surface,
                          borderRadius: BorderRadius.circular(20),
                          border: isSelected ? null : Border.all(color: AppColors.surfaceLight),
                        ),
                        child: Center(child: Text(filter, style: TextStyle(fontSize: 12, fontWeight: isSelected ? FontWeight.w600 : FontWeight.w400, color: isSelected ? Colors.white : AppColors.textSecondary))),
                      ),
                    ),
                  );
                },
              ),
            ),

            const SizedBox(height: 8),

            Expanded(
              child: filtered.isEmpty
                  ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                      Icon(Icons.search_off, size: 56, color: AppColors.textHint.withValues(alpha: 0.5)),
                      const SizedBox(height: 16),
                      const Text('No detections found', style: TextStyle(fontSize: 16, color: AppColors.textHint)),
                    ]))
                  // listview builder is good cuz it only loads the items we see on screen
                  // so it dont lag if we have 1000 items
                  : ListView.builder(
                      padding: const EdgeInsets.fromLTRB(24, 8, 24, 100),
                      itemCount: filtered.length,
                      itemBuilder: (context, index) => _HistoryTile(detection: filtered[index]),
                    ),
            ),
          ]),
        ),
      ),
    );
  }
}

class _HistoryTile extends StatefulWidget {
  final Detection detection;
  const _HistoryTile({required this.detection});

  @override
  State<_HistoryTile> createState() => _HistoryTileState();
}

class _HistoryTileState extends State<_HistoryTile> {
  bool _expanded = false;

  IconData get _icon {
    switch (widget.detection.className) {
      case 'Safe Driving': return Icons.check_circle_outline;
      case 'Drowsy': return Icons.bedtime_outlined;
      case 'Mobile Use': return Icons.phone_android;
      default: return Icons.warning_amber_rounded;
    }
  }

  Color get _color {
    switch (widget.detection.severity) {
      case 'safe': return AppColors.safe;
      case 'warning': return AppColors.warning;
      case 'danger': return AppColors.danger;
      default: return AppColors.textHint;
    }
  }

  @override
  Widget build(BuildContext context) {
    // formatting the dates to look pretty
    final dateFormat = DateFormat('MMM dd, yyyy');
    final timeFormat = DateFormat('hh:mm:ss a');

    // gesture detector so the whole box is clickable
    return GestureDetector(
      // changing state to expanded so it opens up
      onTap: () => setState(() => _expanded = !_expanded),
      child: AnimatedContainer(
        duration: const Duration(milliseconds: 300),
        margin: const EdgeInsets.only(bottom: 10),
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.surface,
          borderRadius: BorderRadius.circular(16),
          border: Border.all(color: _expanded ? _color.withValues(alpha: 0.3) : AppColors.surfaceLight),
        ),
        child: Column(children: [
          Row(children: [
            Container(
              width: 46, height: 46,
              decoration: BoxDecoration(color: _color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(13)),
              child: Icon(_icon, color: _color, size: 24),
            ),
            const SizedBox(width: 14),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(widget.detection.className, style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w600, color: Colors.white)),
              const SizedBox(height: 4),
              Row(children: [
                const Icon(Icons.calendar_today, size: 11, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(dateFormat.format(widget.detection.timestamp), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
                const SizedBox(width: 10),
                const Icon(Icons.access_time, size: 11, color: AppColors.textHint),
                const SizedBox(width: 4),
                Text(timeFormat.format(widget.detection.timestamp), style: const TextStyle(fontSize: 11, color: AppColors.textHint)),
              ]),
            ])),
            Column(crossAxisAlignment: CrossAxisAlignment.end, children: [
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
                decoration: BoxDecoration(color: _color.withValues(alpha: 0.12), borderRadius: BorderRadius.circular(8)),
                child: Text(widget.detection.confidencePercent, style: TextStyle(fontSize: 13, fontWeight: FontWeight.w600, color: _color)),
              ),
              const SizedBox(height: 4),
              Icon(_expanded ? Icons.keyboard_arrow_up : Icons.keyboard_arrow_down, color: AppColors.textHint, size: 20),
            ]),
          ]),
          // animated cross fade makes it open smooth instead of jumping
          AnimatedCrossFade(
            firstChild: const SizedBox.shrink(),
            secondChild: Padding(
              padding: const EdgeInsets.only(top: 14),
              child: Column(children: [
                Divider(color: AppColors.surfaceLight, height: 1),
                const SizedBox(height: 14),
                _DetailRow(label: 'Detection ID', value: widget.detection.id),
                _DetailRow(label: 'Class', value: widget.detection.className),
                _DetailRow(label: 'Severity', value: widget.detection.severityLabel),
                _DetailRow(label: 'Duration', value: widget.detection.formattedDuration),
                _DetailRow(label: 'Date', value: dateFormat.format(widget.detection.timestamp)),
                _DetailRow(label: 'Time', value: timeFormat.format(widget.detection.timestamp)),
                _DetailRow(label: 'Confidence', value: widget.detection.confidencePercent),
                const SizedBox(height: 8),
                Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
                  const Text('Confidence Level', style: TextStyle(fontSize: 11, color: AppColors.textHint)),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(value: widget.detection.confidence, backgroundColor: AppColors.surfaceLight, color: _color, minHeight: 8),
                  ),
                ]),
              ]),
            ),
            crossFadeState: _expanded ? CrossFadeState.showSecond : CrossFadeState.showFirst,
            duration: const Duration(milliseconds: 300),
          ),
        ]),
      ),
    );
  }
}

// detail row is a reusable widget so we dont write the same row 10 times
class _DetailRow extends StatelessWidget {
  final String label;
  final String value;
  const _DetailRow({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Row(mainAxisAlignment: MainAxisAlignment.spaceBetween, children: [
        Text(label, style: const TextStyle(fontSize: 12, color: AppColors.textHint)),
        Text(value, style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w500, color: AppColors.textSecondary)),
      ]),
    );
  }
}
