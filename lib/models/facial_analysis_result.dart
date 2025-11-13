import 'house_brackmann_grade.dart';

class FacialAnalysisResult {
  final HouseBrackmannGrade grade;
  final double asymmetryScore; // 0.0 (simétrico) - 1.0 (asimétrico)
  final Map<String, double> metrics;
  final String affectedSide; // 'left', 'right', 'bilateral', 'none'
  final bool isGenuineParalysis;
  final double confidence; // 0.0-1.0
  final List<String> detectedFeatures;
  final DateTime timestamp;

  FacialAnalysisResult({
    required this.grade,
    required this.asymmetryScore,
    required this.metrics,
    required this.affectedSide,
    required this.isGenuineParalysis,
    required this.confidence,
    required this.detectedFeatures,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  Map<String, dynamic> toJson() {
    return {
      'grade': grade.index + 1,
      'asymmetry_score': asymmetryScore,
      'metrics': metrics,
      'affected_side': affectedSide,
      'is_genuine_paralysis': isGenuineParalysis,
      'confidence': confidence,
      'detected_features': detectedFeatures,
      'timestamp': timestamp.toIso8601String(),
    };
  }

  factory FacialAnalysisResult.fromJson(Map<String, dynamic> json) {
    return FacialAnalysisResult(
      grade: HouseBrackmannGrade.values[(json['grade'] as int) - 1],
      asymmetryScore: (json['asymmetry_score'] as num).toDouble(),
      metrics: Map<String, double>.from(json['metrics']),
      affectedSide: json['affected_side'] as String,
      isGenuineParalysis: json['is_genuine_paralysis'] as bool,
      confidence: (json['confidence'] as num).toDouble(),
      detectedFeatures: List<String>.from(json['detected_features']),
      timestamp: DateTime.parse(json['timestamp'] as String),
    );
  }
}

