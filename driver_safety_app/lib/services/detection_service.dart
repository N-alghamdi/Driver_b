import 'package:flutter/material.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import 'dart:async';
import '../models/detection_model.dart';

// this service handles all detection data from firebase
// it extends changeNotifier so the ui updates automatically when data changes
class DetectionService extends ChangeNotifier {
  List<Detection> _allDetections = [];
  bool _isLoading = false;
  String? _userId;
  StreamSubscription? _subscription;

  List<Detection> get allDetections => _allDetections;
  bool get isLoading => _isLoading;

  DetectionService(this._userId) {
    fetchDetections();
  }

  // called when user logs in or switches accounts
  void updateUser(String? newUserId) {
    if (_userId == newUserId) return;
    _userId = newUserId;
    // clearing the list to restart
    _allDetections = [];
    fetchDetections();
  }

  void fetchDetections() {
    // cancel any old stream first so we dont get duplicate data
    _subscription?.cancel();

    if (_userId == null) {
      _isLoading = false;
      _allDetections = [];
      notifyListeners();
      return;
    }

    _isLoading = true;
    notifyListeners();
    
    // listen to real-time updates from firestore
    // this where part is very important so we only get this user data from firebase
    // so no one see other people data
    _subscription = FirebaseFirestore.instance
        .collection('detections')
        .where('userId', isEqualTo: _userId)
        .snapshots()
        .listen((snapshot) {
      // converting each firestore document into a detection object
      _allDetections = snapshot.docs.map((doc) {
        return Detection.fromFirestore(doc.data(), doc.id);
      }).toList();
      
      // sort them so latest is first
      _allDetections.sort((a, b) => b.timestamp.compareTo(a.timestamp));
      
      _isLoading = false;
      // need to update the ui now
      notifyListeners();
    }, onError: (error) {
      print("Error fetching detections: $error");
      _isLoading = false;
      notifyListeners();
    });
  }

  //  filtering

  List<Detection> getDetectionsByClass(String class_name) {
    final tempList = <Detection>[];
    // loop through and keep only ones that match the class
    for (int i = 0; i < _allDetections.length; i++) {
      if (_allDetections[i].className == class_name) {
        tempList.add(_allDetections[i]);
      }
    }
    return tempList;
  }

  // returns detections within a given time period
  List<Detection> fetchDetectionsForPeriod(Duration period) {
    // cut_off is the earliest allowed timestamp
    final cut_off = DateTime.now().subtract(period);
    final myResult = <Detection>[];
    
    for (int i = 0; i < _allDetections.length; i++) {
      if (_allDetections[i].timestamp.isAfter(cut_off) == true) {
        myResult.add(_allDetections[i]);
      }
    }
    return myResult;
  }

  // returns only todays detections, used by home screen stats
  List<Detection> fetchTodayDetections() {
    final now = DateTime.now();
    // todayStart is midnight so we only get detections from today
    final todayStart = DateTime(now.year, now.month, now.day);
    final result = <Detection>[];
    for (int i = 0; i < _allDetections.length; i++) {
      if (_allDetections[i].timestamp.isAfter(todayStart)) {
        result.add(_allDetections[i]);
      }
    }
    return result;
  }

  // Today's Overview Stats

  // total detections recorded for today
  int get countTotalDetectionsToday => fetchTodayDetections().length;

  // safe rate = number of safe driving detections / total detections today, times 100
  // example: 7 safe out of 10 total = 70% safe rate
  double get calculateSafeDrivingRateToday {
    final todayList = fetchTodayDetections();
    if (todayList.isEmpty) return 100.0;
    
    int countOfSafe = 0;
    
    // looping to see how many time we drove safe today
    // then divide by total to get percentage
    for (int index = 0; index < todayList.length; index++) {
      if (todayList[index].className == 'Safe Driving') {
        countOfSafe++;
      }
    }
    return (countOfSafe / todayList.length) * 100;
  }

  // count non-safe detections today (mobile use and drowsy)
  int get countAlertsToday {
    final today = fetchTodayDetections();
    int count = 0;
    for (int i = 0; i < today.length; i++) {
      if (today[i].className != 'Safe Driving') {
        count++;
      }
    }
    return count;
  }

  // avg confidence = average of all confidence scores from todays detections
  // each detection has a confidence score (0.0-1.0) from the ml model
  double get calculateAvgConfidenceToday {
    final today = fetchTodayDetections();
    if (today.isEmpty) return 0.0;
    double totalConfidence = 0.0;
    for (int i = 0; i < today.length; i++) {
      totalConfidence = totalConfidence + today[i].confidence;
    }
    // divide by count to get the average
    return totalConfidence / today.length;
  }

  // only the first 5 detections for home screen preview
  List<Detection> get recentDetections {
    final result = <Detection>[];
    for (int i = 0; i < _allDetections.length; i++) {
      if (i >= 5) break;
      result.add(_allDetections[i]);
    }
    return result;
  }

  // Notifications (alerts only)

  // returns only non-safe detections for the alerts popup
  List<Detection> get recentAlerts {
    final result = <Detection>[];
    for (int i = 0; i < _allDetections.length; i++) {
      if (_allDetections[i].className != 'Safe Driving') {
        result.add(_allDetections[i]);
        if (result.length >= 20) break; // cap at 20
      }
    }
    return result;
  }

  int get unreadAlertCount {
    return countAlertsToday;
  }

  // Chart data

  // builds a map like { 'safe driving': 45, 'drowsy': 12 } used for pie chart
  Map<String, int> fetchClassDistribution(Duration period) {
    final detections = fetchDetectionsForPeriod(period);
    final dist = <String, int>{};
    
    for (int i = 0; i < detections.length; i++) {
      String name = detections[i].className;
      // if class already exists add 1, otherwise start at 1
      if (dist.containsKey(name)) {
        int currentCount = dist[name]!;
        dist[name] = currentCount + 1;
      } else {
        dist[name] = 1;
      }
    }
    return dist;
  }

  // calculates average confidence per class, used for the confidence card
  Map<String, double> fetchAverageConfidence(Duration period) {
    final detections = fetchDetectionsForPeriod(period);
    final sums = <String, double>{};
    final counts = <String, int>{};
    
    // first loop: add up all confidence numbers per class
    for (int i = 0; i < detections.length; i++) {
      String name = detections[i].className;
      double confidence = detections[i].confidence;
      
      if (sums.containsKey(name)) {
        double currentSum = sums[name]!;
        int currentCount = counts[name]!;
        sums[name] = currentSum + confidence;
        counts[name] = currentCount + 1;
      } else {
        sums[name] = confidence;
        counts[name] = 1;
      }
    }
    
    // second loop: divide sum by count to get average
    final averages = <String, double>{};
    for (String key in sums.keys) {
      double totalSum = sums[key]!;
      int totalCount = counts[key]!;
      averages[key] = totalSum / totalCount;
    }
    return averages;
  }

  // returns number of detections for each of the last N days, used by bar chart
  Map<int, int> fetchDailyDetectionCounts(int days) {
    final now = DateTime.now();
    final counts = <int, int>{};
    for (int i = 0; i < days; i++) {
      // calculate the start and end boundaries for each day
      final day = now.subtract(Duration(days: i));
      final dayStart = DateTime(day.year, day.month, day.day);
      final dayEnd = dayStart.add(const Duration(days: 1));
      counts[i] = _allDetections
          .where((d) => d.timestamp.isAfter(dayStart) && d.timestamp.isBefore(dayEnd))
          .length;
    }
    return counts;
  }

  // safety score based on safe driving percentage over last 7 days
  // different from calculateSafeDrivingRateToday because this uses 7 days not just today
  double get safetyScore {
    if (_allDetections.isEmpty) return 100.0;
    final recent = fetchDetectionsForPeriod(const Duration(days: 7));
    if (recent.isEmpty) return 100.0;
    
    int safeCount = 0;
    for (int i = 0; i < recent.length; i++) {
      if (recent[i].className == 'Safe Driving') {
        safeCount++;
      }
    }
    return (safeCount / recent.length) * 100;
  }

}
