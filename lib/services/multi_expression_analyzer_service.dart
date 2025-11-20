// lib/services/multi_expression_analyzer_service.dart
import 'dart:html' as html;
import '../models/facial_analysis_result.dart';
import '../models/facial_expression_type.dart';
import '../models/multi_expression_analysis.dart';
import '../models/house_brackmann_grade.dart';
import '../utils/facial_metrics.dart';
import 'facial_analyzer_web_service.dart';

/// Servicio de análisis facial multi-expresión con criterios más estrictos
class MultiExpressionAnalyzerService {
  final FacialAnalyzerWebService _baseAnalyzer = FacialAnalyzerWebService();

  /// Analiza múltiples expresiones faciales para un diagnóstico más preciso
  Future<MultiExpressionAnalysis> analyzeMultipleExpressions(
    Map<FacialExpressionType, html.ImageElement> expressionImages,
  ) async {
    // Analizar cada expresión
    final results = <FacialExpressionType, FacialAnalysisResult>{};

    for (final entry in expressionImages.entries) {
      try {
        print('🔍 Analizando expresión: ${entry.key.name}');
        final result = await _baseAnalyzer.analyzeFaceFromImageElement(entry.value);

        // Aplicar ajustes específicos por tipo de expresión
        final adjustedResult = _adjustResultForExpression(result, entry.key);
        results[entry.key] = adjustedResult;

      } catch (e) {
        print('⚠️ Error analizando ${entry.key.name}: $e');
      }
    }

    if (results.isEmpty) {
      throw Exception('No se pudo analizar ninguna expresión facial');
    }

    // Validar que tengamos las expresiones mínimas
    if (!results.containsKey(FacialExpressionType.rest) ||
        !results.containsKey(FacialExpressionType.smile)) {
      throw Exception('Se requieren al menos las expresiones de reposo y sonrisa');
    }

    return _generateMultiExpressionAnalysis(results);
  }

  /// Ajusta el resultado según el tipo de expresión
  FacialAnalysisResult _adjustResultForExpression(
    FacialAnalysisResult result,
    FacialExpressionType expressionType,
  ) {
    // Aplicar pesos específicos según la expresión
    final relevantMetrics = expressionType.relevantMetrics;
    final adjustedMetrics = Map<String, double>.from(result.metrics);

    // Aumentar peso de métricas relevantes para esta expresión
    for (final metric in relevantMetrics) {
      if (adjustedMetrics.containsKey(metric)) {
        // Las métricas relevantes tienen más impacto
        adjustedMetrics[metric] = adjustedMetrics[metric]! * 1.2;
      }
    }

    // Recalcular score con métricas ajustadas
    final newAsymmetryScore = FacialMetrics.calculateOverallAsymmetry(adjustedMetrics);
    final newGrade = FacialMetrics.classifyGrade(newAsymmetryScore);

    return result.copyWith(
      asymmetryScore: newAsymmetryScore,
      grade: newGrade,
      metrics: adjustedMetrics,
    );
  }

  /// Genera el análisis completo multi-expresión
  MultiExpressionAnalysis _generateMultiExpressionAnalysis(
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    print('\n🔬 === ANÁLISIS MULTI-EXPRESIÓN ===');
    print('Expresiones analizadas: ${results.length}');

    // 1. Agregar métricas con validación cruzada
    final aggregatedMetrics = _aggregateMetricsWithCrossValidation(results);

    // 2. Calcular score final con criterios más estrictos
    final finalScore = _calculateStrictFinalScore(results, aggregatedMetrics);

    // 3. Clasificar con umbrales más exigentes
    final finalGrade = _classifyWithStrictCriteria(finalScore, results);

    // 4. Determinar lado afectado con consenso
    final affectedSide = _determineSideWithConsensus(results);

    // 5. Calcular confianza basada en consistencia
    final confidence = _calculateMultiExpressionConfidence(results);

    // 6. Identificar hallazgos críticos
    final criticalFindings = _identifyCriticalFindings(results, aggregatedMetrics);

    // 7. Generar recomendaciones
    final recommendations = _generateRecommendations(finalGrade, results);

    print('📊 Score final: ${(finalScore * 100).toStringAsFixed(1)}%');
    print('🏥 Grado final: ${finalGrade.description}');
    print('📍 Lado afectado: $affectedSide');
    print('✅ Confianza: ${(confidence * 100).toStringAsFixed(0)}%');
    print('=====================================\n');

    return MultiExpressionAnalysis(
      expressionResults: results,
      finalGrade: finalGrade,
      finalAsymmetryScore: finalScore,
      affectedSide: affectedSide,
      confidence: confidence,
      criticalFindings: criticalFindings,
      recommendations: recommendations,
      aggregatedMetrics: aggregatedMetrics,
    );
  }

  /// Agrega métricas con validación cruzada entre expresiones
  Map<String, double> _aggregateMetricsWithCrossValidation(
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    final aggregated = <String, double>{};
    final metricsByKey = <String, List<double>>{};

    // Recopilar todas las métricas
    for (final result in results.values) {
      for (final entry in result.metrics.entries) {
        metricsByKey.putIfAbsent(entry.key, () => []).add(entry.value);
      }
    }

    // Para cada métrica, usar validación cruzada
    for (final entry in metricsByKey.entries) {
      final values = entry.value;

      if (values.isEmpty) continue;

      // Eliminar outliers (valores extremos que podrían ser errores)
      final sorted = List<double>.from(values)..sort();
      final q1Index = (values.length * 0.25).floor();
      final q3Index = (values.length * 0.75).floor();
      final q1 = sorted[q1Index];
      final q3 = sorted[q3Index];
      final iqr = q3 - q1;
      final lowerBound = q1 - 1.5 * iqr;
      final upperBound = q3 + 1.5 * iqr;

      // Filtrar outliers
      final filtered = values.where((v) => v >= lowerBound && v <= upperBound).toList();

      if (filtered.isEmpty) {
        // Si todos son outliers, usar la mediana
        aggregated[entry.key] = sorted[sorted.length ~/ 2];
      } else {
        // Usar el promedio ponderado favoreciendo valores más altos (más conservador)
        filtered.sort();
        final median = filtered[filtered.length ~/ 2];
        final max = filtered.last;
        // 60% mediana + 40% máximo = enfoque conservador
        aggregated[entry.key] = (median * 0.6 + max * 0.4);
      }
    }

    return aggregated;
  }

  /// Calcula score final con criterios más estrictos
  double _calculateStrictFinalScore(
    Map<FacialExpressionType, FacialAnalysisResult> results,
    Map<String, double> aggregatedMetrics,
  ) {
    // Criterio 1: Score base de métricas agregadas
    final baseScore = FacialMetrics.calculateOverallAsymmetry(aggregatedMetrics);

    // Criterio 2: Peor caso entre todas las expresiones (enfoque conservador)
    final worstScore = results.values
        .map((r) => r.asymmetryScore)
        .reduce((a, b) => a > b ? a : b);

    // Criterio 3: Promedio ponderado de expresiones críticas
    double criticalExpressionsScore = 0.0;
    int criticalCount = 0;

    final criticalExpressions = [
      FacialExpressionType.smile,
      FacialExpressionType.eyesClosed,
      FacialExpressionType.eyebrowsRaised,
    ];

    for (final expr in criticalExpressions) {
      if (results.containsKey(expr)) {
        criticalExpressionsScore += results[expr]!.asymmetryScore;
        criticalCount++;
      }
    }

    final avgCriticalScore = criticalCount > 0
        ? criticalExpressionsScore / criticalCount
        : baseScore;

    // Combinación conservadora:
    // 30% base, 30% peor caso, 40% expresiones críticas
    final finalScore = (baseScore * 0.30) +
                      (worstScore * 0.30) +
                      (avgCriticalScore * 0.40);

    return finalScore;
  }

  /// Clasifica con criterios más estrictos que el análisis simple
  HouseBrackmannGrade _classifyWithStrictCriteria(
    double score,
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    // Umbrales MÁS ESTRICTOS que el análisis simple
    // Grado I: < 0.08 (antes 0.10)
    // Grado II: 0.08-0.20 (antes 0.10-0.25)
    // Grado III: 0.20-0.35 (antes 0.25-0.40)
    // etc.

    HouseBrackmannGrade baseGrade;

    if (score < 0.08) {
      baseGrade = HouseBrackmannGrade.I;
    } else if (score < 0.20) {
      baseGrade = HouseBrackmannGrade.II;
    } else if (score < 0.35) {
      baseGrade = HouseBrackmannGrade.III;
    } else if (score < 0.55) {
      baseGrade = HouseBrackmannGrade.IV;
    } else if (score < 0.75) {
      baseGrade = HouseBrackmannGrade.V;
    } else {
      baseGrade = HouseBrackmannGrade.VI;
    }

    // CRITERIO ADICIONAL: Verificar hallazgos críticos específicos
    // Si hay lagoftalmos severo en eyesClosed, mínimo grado III
    if (results.containsKey(FacialExpressionType.eyesClosed)) {
      final eyeDeficit = results[FacialExpressionType.eyesClosed]!
          .metrics['eye_closure_deficit'] ?? 0.0;

      if (eyeDeficit > 0.50 && baseGrade.index < 2) {
        print('⚠️ Upgrade a Grado III por lagoftalmos severo');
        baseGrade = HouseBrackmannGrade.III;
      }
    }

    // Si hay asimetría severa en sonrisa, mínimo grado III
    if (results.containsKey(FacialExpressionType.smile)) {
      final mouthAsymmetry = results[FacialExpressionType.smile]!
          .metrics['mouth_asymmetry'] ?? 0.0;

      if (mouthAsymmetry > 0.45 && baseGrade.index < 2) {
        print('⚠️ Upgrade a Grado III por asimetría labial severa');
        baseGrade = HouseBrackmannGrade.III;
      }
    }

    return baseGrade;
  }

  /// Determina lado afectado con consenso entre expresiones
  String _determineSideWithConsensus(
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    final sideVotes = <String, int>{
      'left': 0,
      'right': 0,
      'bilateral': 0,
      'none': 0,
    };

    // Votar por cada expresión
    for (final result in results.values) {
      sideVotes[result.affectedSide] = (sideVotes[result.affectedSide] ?? 0) + 1;
    }

    // Encontrar consenso (mayoría simple)
    String consensus = 'none';
    int maxVotes = 0;

    for (final entry in sideVotes.entries) {
      if (entry.value > maxVotes) {
        maxVotes = entry.value;
        consensus = entry.key;
      }
    }

    // Si no hay consenso claro (empate), usar bilateral
    final totalVotes = sideVotes.values.reduce((a, b) => a + b);
    if (maxVotes < totalVotes / 2 && maxVotes > 1) {
      return 'bilateral';
    }

    return consensus;
  }

  /// Calcula confianza basada en consistencia entre expresiones
  double _calculateMultiExpressionConfidence(
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    double confidence = 1.0;

    // Factor 1: Número de expresiones analizadas
    final expressionCount = results.length;
    if (expressionCount >= 4) {
      confidence *= 1.0; // Todas las expresiones críticas
    } else if (expressionCount >= 3) {
      confidence *= 0.9; // Mayoría de expresiones
    } else {
      confidence *= 0.75; // Mínimas expresiones
    }

    // Factor 2: Consistencia entre expresiones
    if (results.length > 1) {
      final scores = results.values.map((r) => r.asymmetryScore).toList();
      final mean = scores.reduce((a, b) => a + b) / scores.length;
      final variance = scores
          .map((s) => (s - mean) * (s - mean))
          .reduce((a, b) => a + b) / scores.length;

      // Alta varianza = baja confianza
      if (variance < 0.02) {
        confidence *= 1.0; // Muy consistente
      } else if (variance < 0.05) {
        confidence *= 0.9; // Consistente
      } else if (variance < 0.10) {
        confidence *= 0.8; // Moderadamente consistente
      } else {
        confidence *= 0.6; // Inconsistente
      }
    }

    // Factor 3: Confianza individual de cada análisis
    final avgIndividualConfidence = results.values
        .map((r) => r.confidence)
        .reduce((a, b) => a + b) / results.length;
    confidence *= avgIndividualConfidence;

    // Factor 4: Consenso en lado afectado
    final sideVotes = <String, int>{};
    for (final result in results.values) {
      sideVotes[result.affectedSide] = (sideVotes[result.affectedSide] ?? 0) + 1;
    }
    final maxVotes = sideVotes.values.reduce((a, b) => a > b ? a : b);
    final consensusRatio = maxVotes / results.length;
    confidence *= consensusRatio;

    return confidence.clamp(0.0, 1.0);
  }

  /// Identifica hallazgos críticos específicos
  List<String> _identifyCriticalFindings(
    Map<FacialExpressionType, FacialAnalysisResult> results,
    Map<String, double> aggregatedMetrics,
  ) {
    final findings = <String>[];

    // Análisis de cierre ocular (eyesClosed)
    if (results.containsKey(FacialExpressionType.eyesClosed)) {
      final eyeDeficit = results[FacialExpressionType.eyesClosed]!
          .metrics['eye_closure_deficit'] ?? 0.0;

      if (eyeDeficit > 0.60) {
        findings.add('🔴 CRÍTICO: Lagoftalmos severo - Incapacidad casi total de cerrar el ojo');
        findings.add('⚠️ RIESGO: Alta probabilidad de úlcera corneal');
      } else if (eyeDeficit > 0.40) {
        findings.add('🟡 Lagoftalmos moderado-severo - Cierre ocular significativamente comprometido');
      } else if (eyeDeficit > 0.25) {
        findings.add('🟢 Lagoftalmos leve - Cierre ocular levemente reducido');
      }
    }

    // Análisis de sonrisa (smile)
    if (results.containsKey(FacialExpressionType.smile)) {
      final mouthAsymmetry = results[FacialExpressionType.smile]!
          .metrics['mouth_asymmetry'] ?? 0.0;

      if (mouthAsymmetry > 0.50) {
        findings.add('🔴 Asimetría labial muy severa al sonreír - Comisura muy caída');
      } else if (mouthAsymmetry > 0.35) {
        findings.add('🟡 Asimetría labial moderada-severa al sonreír');
      } else if (mouthAsymmetry > 0.20) {
        findings.add('🟢 Asimetría labial leve a moderada al sonreír');
      }
    }

    // Análisis de cejas (eyebrowsRaised)
    if (results.containsKey(FacialExpressionType.eyebrowsRaised)) {
      final browAsymmetry = results[FacialExpressionType.eyebrowsRaised]!
          .metrics['eyebrow_asymmetry'] ?? 0.0;

      if (browAsymmetry > 0.45) {
        findings.add('🔴 Parálisis frontal severa - Sin elevación de ceja');
      } else if (browAsymmetry > 0.30) {
        findings.add('🟡 Función frontal moderadamente comprometida');
      } else if (browAsymmetry > 0.18) {
        findings.add('🟢 Función frontal levemente reducida');
      }
    }

    // Análisis de reposo (rest)
    if (results.containsKey(FacialExpressionType.rest)) {
      final nasolabialFold = results[FacialExpressionType.rest]!
          .metrics['nasolabial_fold'] ?? 0.0;

      if (nasolabialFold > 0.35) {
        findings.add('🔴 Pérdida marcada de pliegue nasolabial en reposo');
      } else if (nasolabialFold > 0.22) {
        findings.add('🟡 Pliegue nasolabial moderadamente asimétrico');
      }
    }

    // Si no hay hallazgos críticos
    if (findings.isEmpty) {
      findings.add('✅ No se detectaron hallazgos críticos significativos');
    }

    return findings;
  }

  /// Genera recomendaciones basadas en el análisis
  List<String> _generateRecommendations(
    HouseBrackmannGrade grade,
    Map<FacialExpressionType, FacialAnalysisResult> results,
  ) {
    final recommendations = <String>[];

    // Recomendaciones según grado
    switch (grade) {
      case HouseBrackmannGrade.I:
        recommendations.add('✅ Función facial normal - Seguimiento rutinario');
        recommendations.add('📅 Evaluación de control en 6 meses');
        break;

      case HouseBrackmannGrade.II:
        recommendations.add('🟢 Disfunción leve - Considerar fisioterapia facial');
        recommendations.add('📅 Reevaluación en 2-3 meses');
        recommendations.add('💪 Ejercicios de rehabilitación facial diarios');
        break;

      case HouseBrackmannGrade.III:
        recommendations.add('🟡 Disfunción moderada - Fisioterapia especializada RECOMENDADA');
        recommendations.add('👨‍⚕️ Evaluación neurológica si no ha sido realizada');
        recommendations.add('📅 Reevaluación mensual para monitorear progresión');
        recommendations.add('💪 Programa intensivo de rehabilitación facial');
        break;

      case HouseBrackmannGrade.IV:
        recommendations.add('🟠 Disfunción moderada-severa - REQUIERE atención especializada');
        recommendations.add('🚨 Evaluación neurológica URGENTE si no se ha realizado');
        recommendations.add('💊 Considerar tratamiento farmacológico (corticoides, antivirales)');
        recommendations.add('💪 Fisioterapia facial intensiva obligatoria');
        recommendations.add('📅 Reevaluación cada 2 semanas');
        break;

      case HouseBrackmannGrade.V:
      case HouseBrackmannGrade.VI:
        recommendations.add('🔴 Parálisis severa/completa - ATENCIÓN MÉDICA INMEDIATA');
        recommendations.add('🏥 Hospitalización o consulta neurológica URGENTE');
        recommendations.add('💊 Tratamiento farmacológico intensivo necesario');
        recommendations.add('👁️ Protección ocular CRÍTICA (lágrimas artificiales, parche nocturno)');
        recommendations.add('💪 Rehabilitación facial bajo supervisión médica');
        recommendations.add('📅 Evaluación semanal hasta mejoría significativa');
        break;
    }

    // Recomendaciones específicas por hallazgos
    if (results.containsKey(FacialExpressionType.eyesClosed)) {
      final eyeDeficit = results[FacialExpressionType.eyesClosed]!
          .metrics['eye_closure_deficit'] ?? 0.0;

      if (eyeDeficit > 0.40) {
        recommendations.add('👁️ IMPORTANTE: Usar lágrimas artificiales cada 2-3 horas');
        recommendations.add('😴 Usar parche ocular o cinta adhesiva para dormir');
        recommendations.add('⚕️ Evaluación oftalmológica recomendada');
      }
    }

    return recommendations;
  }

  Future<void> init() => _baseAnalyzer.init();

  void dispose() => _baseAnalyzer.dispose();
}

