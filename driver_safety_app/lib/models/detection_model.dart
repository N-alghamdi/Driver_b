import 'dart:math';
import 'package:cloud_firestore/cloud_firestore.dart';

class Detection {
  final String id;
  final String className;
  final double confidence;
  final DateTime timestamp;
  final String severity;
  final int durationSeconds;

  Detection({
    required this.id,
    required this.className,
    required this.confidence,
    required this.timestamp,
    required this.severity,
    required this.durationSeconds,
  });

  factory Detection.fromFirestore(Map<String, dynamic> data, String documentId) {
    // parsing data from firebase, checking each field exists before using it
    // so the app doesnt crash if a field is missing from the document
    String cName = 'Unknown';
    if (data.containsKey('className') && data['className'] != null) {
      cName = data['className'];
    }

    double conf = 0.0;
    if (data.containsKey('confidence') && data['confidence'] != null) {
      conf = data['confidence'].toDouble();
    }

    DateTime ts = DateTime.now();
    if (data.containsKey('timestamp') && data['timestamp'] != null) {
      ts = (data['timestamp'] as Timestamp).toDate();
    }

    String sev = 'unknown';
    if (data.containsKey('severity') && data['severity'] != null) {
      sev = data['severity'];
    }

    int dur = 0;
    if (data.containsKey('durationSeconds') && data['durationSeconds'] != null) {
      dur = data['durationSeconds'];
    }

    return Detection(
      id: documentId,
      className: cName,
      confidence: conf,
      timestamp: ts,
      severity: sev,
      durationSeconds: dur,
    );
  }

  String get severityLabel {
    switch (severity) {
      case 'safe':
        return 'Safe';
      case 'warning':
        return 'Warning';
      case 'danger':
        return 'Danger';
      default:
        return 'Unknown';
    }
  }

  String get confidencePercent => '${(confidence * 100).toStringAsFixed(1)}%';

  String get formattedDuration {
    if (durationSeconds < 60) return '${durationSeconds}s';
    final minutes = durationSeconds ~/ 60;
    final seconds = durationSeconds % 60;
    return '${minutes}m ${seconds}s';
  }

  // generates fake detection data for demo purposes
  // seed 42 so results are the same every time
  static List<Detection> generateMockData({int count = 120}) {
    final random = Random(42);

    // Only 3 classes as per the project
    final classes = [
      {'name': 'Safe Driving', 'severity': 'safe'},
      {'name': 'Mobile Use', 'severity': 'warning'},
      {'name': 'Drowsy', 'severity': 'danger'},
    ];

    final now = DateTime.now();
    final detections = <Detection>[];

    for (int i = 0; i < count; i++) {
      // Spread data across 35 days so week/month/all show different results
      final daysAgo = random.nextInt(35);
      final hoursAgo = random.nextInt(16) + 6; // between 6am-10pm
      final minutesAgo = random.nextInt(60);

      // weighted probability: 55% safe, 25% mobile use, 20% drowsy
      int classIndex;
      final roll = random.nextDouble();
      if (roll < 0.55) {
        classIndex = 0; // Safe Driving
      } else if (roll < 0.80) {
        classIndex = 1; // Mobile Use
      } else {
        classIndex = 2; // Drowsy
      }
      final classInfo = classes[classIndex];

      // Confidence scores based on class
      double confidence;
      if (classInfo['name'] == 'Safe Driving') {
        confidence = 0.82 + random.nextDouble() * 0.17; // 82%-99%
      } else if (classInfo['name'] == 'Mobile Use') {
        confidence = 0.60 + random.nextDouble() * 0.35; // 60%-95%
      } else {
        confidence = 0.55 + random.nextDouble() * 0.40; // 55%-95%
      }

      detections.add(Detection(
        id: 'DET-${(i + 1).toString().padLeft(4, '0')}',
        className: classInfo['name']!,
        confidence: confidence,
        timestamp: DateTime(
          now.year,
          now.month,
          now.day - daysAgo,
          hoursAgo,
          minutesAgo,
          random.nextInt(60),
        ),
        severity: classInfo['severity']!,
        durationSeconds: 2 + random.nextInt(25),
      ));
    }

    detections.sort((a, b) => b.timestamp.compareTo(a.timestamp));
    return detections;
  }
}
