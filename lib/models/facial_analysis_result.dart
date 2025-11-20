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
  final String? label; // etiqueta opcional para referencias
  final String? imageUrl; // url pública si se sube la imagen

  FacialAnalysisResult({
    required this.grade,
    required this.asymmetryScore,
    required this.metrics,
    required this.affectedSide,
    required this.isGenuineParalysis,
    required this.confidence,
    required this.detectedFeatures,
    DateTime? timestamp,
    this.label,
    this.imageUrl,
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
      'label': label,
      'image_url': imageUrl,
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
      label: json.containsKey('label') ? json['label'] as String? : null,
      imageUrl: json.containsKey('image_url') ? json['image_url'] as String? : null,
    );
  }

  FacialAnalysisResult copyWith({
    HouseBrackmannGrade? grade,
    double? asymmetryScore,
    Map<String, double>? metrics,
    String? affectedSide,
    bool? isGenuineParalysis,
    double? confidence,
    List<String>? detectedFeatures,
    DateTime? timestamp,
    String? label,
    String? imageUrl,
  }) {
    return FacialAnalysisResult(
      grade: grade ?? this.grade,
      asymmetryScore: asymmetryScore ?? this.asymmetryScore,
      metrics: metrics ?? Map<String, double>.from(this.metrics),
      affectedSide: affectedSide ?? this.affectedSide,
      isGenuineParalysis: isGenuineParalysis ?? this.isGenuineParalysis,
      confidence: confidence ?? this.confidence,
      detectedFeatures: detectedFeatures ?? List<String>.from(this.detectedFeatures),
      timestamp: timestamp ?? this.timestamp,
      label: label ?? this.label,
      imageUrl: imageUrl ?? this.imageUrl,
    );
  }
}
