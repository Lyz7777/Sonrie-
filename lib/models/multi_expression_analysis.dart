// lib/models/multi_expression_analysis.dart
import 'facial_analysis_result.dart';
import 'facial_expression_type.dart';
import 'house_brackmann_grade.dart';

/// Resultado de análisis facial con múltiples expresiones
class MultiExpressionAnalysis {
  final Map<FacialExpressionType, FacialAnalysisResult> expressionResults;
  final HouseBrackmannGrade finalGrade;
  final double finalAsymmetryScore;
  final String affectedSide;
  final double confidence;
  final List<String> criticalFindings;
  final List<String> recommendations;
  final Map<String, double> aggregatedMetrics;
  final DateTime timestamp;

  MultiExpressionAnalysis({
    required this.expressionResults,
    required this.finalGrade,
    required this.finalAsymmetryScore,
    required this.affectedSide,
    required this.confidence,
    required this.criticalFindings,
    required this.recommendations,
    required this.aggregatedMetrics,
    DateTime? timestamp,
  }) : timestamp = timestamp ?? DateTime.now();

  /// Obtiene el resultado de una expresión específica
  FacialAnalysisResult? getResultForExpression(FacialExpressionType type) {
    return expressionResults[type];
  }

  /// Verifica si tiene todas las expresiones mínimas requeridas
  bool get hasMinimumExpressions {
    return expressionResults.containsKey(FacialExpressionType.rest) &&
           expressionResults.containsKey(FacialExpressionType.smile) &&
           expressionResults.containsKey(FacialExpressionType.eyesClosed);
  }

  /// Cuenta cuántas expresiones fueron analizadas
  int get expressionCount => expressionResults.length;

  /// Verifica si el análisis es completo (todas las expresiones)
  bool get isComplete => expressionCount >= 4;

  /// Obtiene el peor resultado entre todas las expresiones
  FacialAnalysisResult get worstResult {
    return expressionResults.values
        .reduce((a, b) => a.asymmetryScore > b.asymmetryScore ? a : b);
  }

  /// Obtiene el mejor resultado entre todas las expresiones
  FacialAnalysisResult get bestResult {
    return expressionResults.values
        .reduce((a, b) => a.asymmetryScore < b.asymmetryScore ? a : b);
  }

  /// Calcula la consistencia entre expresiones (0-1, donde 1 es muy consistente)
  double get consistency {
    if (expressionResults.length < 2) return 1.0;

    final scores = expressionResults.values
        .map((r) => r.asymmetryScore)
        .toList();

    final mean = scores.reduce((a, b) => a + b) / scores.length;
    final variance = scores
        .map((s) => (s - mean) * (s - mean))
        .reduce((a, b) => a + b) / scores.length;

    // Normalizar: baja varianza = alta consistencia
    return 1.0 - (variance * 2).clamp(0.0, 1.0);
  }

  Map<String, dynamic> toJson() {
    return {
      'expression_results': expressionResults.map(
        (key, value) => MapEntry(key.name, value.toJson()),
      ),
      'final_grade': finalGrade.index + 1,
      'final_asymmetry_score': finalAsymmetryScore,
      'affected_side': affectedSide,
      'confidence': confidence,
      'critical_findings': criticalFindings,
      'recommendations': recommendations,
      'aggregated_metrics': aggregatedMetrics,
      'timestamp': timestamp.toIso8601String(),
      'expression_count': expressionCount,
      'consistency': consistency,
    };
  }
}
// lib/models/facial_expression_type.dart

/// Tipos de expresiones faciales para análisis completo según House-Brackmann
enum FacialExpressionType {
  rest,           // Reposo - cara neutral
  smile,          // Sonrisa - evalúa asimetría de comisuras
  eyesClosed,     // Ojos cerrados - evalúa lagoftalmos
  eyebrowsRaised, // Cejas levantadas - evalúa función frontal
  mouthOpen,      // Boca abierta - evalúa movilidad
  noseScrunch,    // Arrugar nariz - evalúa función nasal
}

extension FacialExpressionTypeExtension on FacialExpressionType {
  String get name {
    switch (this) {
      case FacialExpressionType.rest:
        return 'Reposo';
      case FacialExpressionType.smile:
        return 'Sonrisa';
      case FacialExpressionType.eyesClosed:
        return 'Ojos cerrados';
      case FacialExpressionType.eyebrowsRaised:
        return 'Cejas levantadas';
      case FacialExpressionType.mouthOpen:
        return 'Boca abierta';
      case FacialExpressionType.noseScrunch:
        return 'Arrugar nariz';
    }
  }

  String get description {
    switch (this) {
      case FacialExpressionType.rest:
        return 'Cara neutral, sin expresión';
      case FacialExpressionType.smile:
        return 'Sonreír mostrando dientes';
      case FacialExpressionType.eyesClosed:
        return 'Cerrar los ojos con fuerza';
      case FacialExpressionType.eyebrowsRaised:
        return 'Levantar las cejas como sorprendido';
      case FacialExpressionType.mouthOpen:
        return 'Abrir la boca ampliamente';
      case FacialExpressionType.noseScrunch:
        return 'Arrugar la nariz';
    }
  }

  String get icon {
    switch (this) {
      case FacialExpressionType.rest:
        return '😐';
      case FacialExpressionType.smile:
        return '😊';
      case FacialExpressionType.eyesClosed:
        return '😑';
      case FacialExpressionType.eyebrowsRaised:
        return '😲';
      case FacialExpressionType.mouthOpen:
        return '😮';
      case FacialExpressionType.noseScrunch:
        return '😤';
    }
  }

  String get instruction {
    switch (this) {
      case FacialExpressionType.rest:
        return 'Mantén tu cara relajada, mirando al frente sin hacer ninguna expresión';
      case FacialExpressionType.smile:
        return 'Sonríe ampliamente mostrando los dientes, como si fuera una foto feliz';
      case FacialExpressionType.eyesClosed:
        return 'Cierra los ojos con fuerza, apretando los párpados lo más que puedas';
      case FacialExpressionType.eyebrowsRaised:
        return 'Levanta las cejas todo lo que puedas, como si estuvieras muy sorprendido';
      case FacialExpressionType.mouthOpen:
        return 'Abre la boca ampliamente, como diciendo "Aaaaaah"';
      case FacialExpressionType.noseScrunch:
        return 'Arruga la nariz y levanta el labio superior, como si olieras algo malo';
    }
  }

  /// Métricas que son más importantes para esta expresión
  List<String> get relevantMetrics {
    switch (this) {
      case FacialExpressionType.rest:
        return ['nasolabial_fold', 'eyebrow_asymmetry', 'mouth_asymmetry'];
      case FacialExpressionType.smile:
        return ['mouth_asymmetry', 'lip_corner_symmetry', 'nasolabial_fold'];
      case FacialExpressionType.eyesClosed:
        return ['eye_closure_deficit', 'ear_left', 'ear_right'];
      case FacialExpressionType.eyebrowsRaised:
        return ['eyebrow_asymmetry', 'eyebrow_elevation_diff'];
      case FacialExpressionType.mouthOpen:
        return ['mouth_asymmetry', 'mar', 'lip_corner_symmetry'];
      case FacialExpressionType.noseScrunch:
        return ['nasolabial_fold', 'eyebrow_asymmetry'];
    }
  }

  /// Umbrales más estrictos para esta expresión
  Map<String, double> get strictThresholds {
    switch (this) {
      case FacialExpressionType.rest:
        return {
          'mouth_asymmetry': 0.08,
          'eyebrow_asymmetry': 0.07,
          'nasolabial_fold': 0.10,
        };
      case FacialExpressionType.smile:
        return {
          'mouth_asymmetry': 0.15,
          'lip_corner_symmetry': 0.12,
          'nasolabial_fold': 0.18,
        };
      case FacialExpressionType.eyesClosed:
        return {
          'eye_closure_deficit': 0.10,
          'ear_left': 0.08,
          'ear_right': 0.08,
        };
      case FacialExpressionType.eyebrowsRaised:
        return {
          'eyebrow_asymmetry': 0.15,
          'eyebrow_elevation_diff': 0.12,
        };
      case FacialExpressionType.mouthOpen:
        return {
          'mouth_asymmetry': 0.12,
          'mar': 0.20,
        };
      case FacialExpressionType.noseScrunch:
        return {
          'nasolabial_fold': 0.20,
        };
    }
  }
}

