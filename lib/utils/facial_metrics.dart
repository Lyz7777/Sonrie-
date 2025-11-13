import 'dart:math';
import '../models/house_brackmann_grade.dart';

class FacialMetrics {
  // Calcular asimetría de comisuras labiales
  static double calculateMouthAsymmetry(Map<String, dynamic> landmarks) {
    if (!landmarks.containsKey('leftMouth') || !landmarks.containsKey('rightMouth')) {
      return 0.0;
    }

    final leftCorner = landmarks['leftMouth'] as Map<String, double>;
    final rightCorner = landmarks['rightMouth'] as Map<String, double>;
    final noseTip = landmarks['noseTip'] as Map<String, double>? ?? {'x': 0.0, 'y': 0.0};

    final leftHeight = (leftCorner['y']! - noseTip['y']!).abs();
    final rightHeight = (rightCorner['y']! - noseTip['y']!).abs();

    final avgHeight = (leftHeight + rightHeight) / 2;
    if (avgHeight == 0) return 0.0;

    return (leftHeight - rightHeight).abs() / avgHeight;
  }

  // Calcular déficit de cierre ocular
  static double calculateEyeClosureDeficit(Map<String, dynamic> landmarks) {
    if (!landmarks.containsKey('leftEye') || !landmarks.containsKey('rightEye')) {
      return 0.0;
    }

    final leftEye = landmarks['leftEye'] as Map<String, double>;
    final rightEye = landmarks['rightEye'] as Map<String, double>;

    final leftEyeHeight = leftEye['height'] ?? 0.0;
    final rightEyeHeight = rightEye['height'] ?? 0.0;

    final avgHeight = (leftEyeHeight + rightEyeHeight) / 2;
    if (avgHeight == 0) return 0.0;

    return (leftEyeHeight - rightEyeHeight).abs() / avgHeight;
  }

  // Calcular asimetría de cejas
  static double calculateEyebrowAsymmetry(Map<String, dynamic> landmarks) {
    if (!landmarks.containsKey('leftEyebrow') || !landmarks.containsKey('rightEyebrow')) {
      return 0.0;
    }

    final leftBrow = landmarks['leftEyebrow'] as Map<String, double>;
    final rightBrow = landmarks['rightEyebrow'] as Map<String, double>;
    final nasion = landmarks['nasion'] as Map<String, double>? ?? {'x': 0.0, 'y': 0.0};

    final leftDistance = (leftBrow['y']! - nasion['y']!).abs();
    final rightDistance = (rightBrow['y']! - nasion['y']!).abs();

    final avgDistance = (leftDistance + rightDistance) / 2;
    if (avgDistance == 0) return 0.0;

    return (leftDistance - rightDistance).abs() / avgDistance;
  }

  // Calcular asimetría del pliegue nasolabial
  static double calculateNasolabialFoldAsymmetry(Map<String, dynamic> landmarks) {
    // Implementación simplificada
    return 0.0;
  }

  // Calcular score global de asimetría
  static double calculateOverallAsymmetry(Map<String, double> metrics) {
    final mouthWeight = 0.40;
    final eyeWeight = 0.30;
    final eyebrowWeight = 0.20;
    final nasolabialWeight = 0.10;

    return (metrics['mouth_asymmetry'] ?? 0.0) * mouthWeight +
        (metrics['eye_closure_deficit'] ?? 0.0) * eyeWeight +
        (metrics['eyebrow_asymmetry'] ?? 0.0) * eyebrowWeight +
        (metrics['nasolabial_fold'] ?? 0.0) * nasolabialWeight;
  }

  // Clasificar según escala House-Brackmann
  static HouseBrackmannGrade classifyGrade(double asymmetryScore) {
    if (asymmetryScore < 0.05) return HouseBrackmannGrade.I;
    if (asymmetryScore < 0.15) return HouseBrackmannGrade.II;
    if (asymmetryScore < 0.30) return HouseBrackmannGrade.III;
    if (asymmetryScore < 0.50) return HouseBrackmannGrade.IV;
    if (asymmetryScore < 0.75) return HouseBrackmannGrade.V;
    return HouseBrackmannGrade.VI;
  }

  // Determinar lado afectado
  static String determineSide(Map<String, double> metrics, Map<String, dynamic> landmarks) {
    // Analizar métricas individuales para determinar el lado
    double leftScore = 0.0;
    double rightScore = 0.0;

    // Análisis de boca
    if (landmarks.containsKey('leftMouth') && landmarks.containsKey('rightMouth')) {
      final leftMouth = landmarks['leftMouth'] as Map<String, double>;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>;

      if (leftMouth['y']! < rightMouth['y']!) {
        rightScore += 1.0;
      } else {
        leftScore += 1.0;
      }
    }

    // Análisis de ojos
    if (landmarks.containsKey('leftEye') && landmarks.containsKey('rightEye')) {
      final leftEye = landmarks['leftEye'] as Map<String, double>;
      final rightEye = landmarks['rightEye'] as Map<String, double>;

      final leftHeight = leftEye['height'] ?? 0.0;
      final rightHeight = rightEye['height'] ?? 0.0;

      if (leftHeight < rightHeight) {
        leftScore += 1.0;
      } else if (rightHeight < leftHeight) {
        rightScore += 1.0;
      }
    }

    if (leftScore > rightScore) return 'left';
    if (rightScore > leftScore) return 'right';
    if (metrics['mouth_asymmetry']! > 0.3 || metrics['eye_closure_deficit']! > 0.3) {
      return 'bilateral';
    }
    return 'none';
  }

  // Calcular confianza del diagnóstico
  static double calculateConfidence(Map<String, double> metrics) {
    // Mayor asimetría = mayor confianza (si es consistente)
    final avgMetric = metrics.values.reduce((a, b) => a + b) / metrics.length;

    // Confianza basada en la consistencia de las métricas
    final variance = metrics.values.map((v) => pow(v - avgMetric, 2)).reduce((a, b) => a + b) / metrics.length;
    final stdDev = sqrt(variance);

    // Baja variabilidad = alta confianza
    final consistency = 1.0 - min(stdDev * 2, 1.0);

    // Si hay asimetría significativa y consistente, alta confianza
    if (avgMetric > 0.15 && consistency > 0.7) {
      return min(0.95, consistency);
    }

    return max(0.5, consistency);
  }
}

