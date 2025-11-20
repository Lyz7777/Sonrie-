// lib/utils/facial_metrics.dart
import 'dart:math';
import '../models/house_brackmann_grade.dart';

class FacialMetrics {
  /// Calcula la asimetría de la boca - Detecta desviaciones laterales
  static double calculateMouthAsymmetry(Map<String, dynamic> landmarks) {
    try {
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;
      final noseBase = landmarks['noseBase'] as Map<String, double>?;
      final upperLip = landmarks['upperLip'] as Map<String, double>?;

      if (leftMouth == null || rightMouth == null || noseBase == null) {
        return 0.0;
      }

      // Método 1: Comparar distancias desde la nariz a cada comisura
      final distLeft = _euclideanDistance(leftMouth, noseBase);
      final distRight = _euclideanDistance(rightMouth, noseBase);

      if (distLeft == 0 || distRight == 0) return 0.0;

      final distanceAsymmetry = (distLeft - distRight).abs() / max(distLeft, distRight);

      // Método 2: Detectar desviación lateral del centro de la boca
      if (upperLip != null) {
        // Calcular el punto medio entre las comisuras
        final mouthCenterX = (leftMouth['x']! + rightMouth['x']!) / 2;
        final noseCenterX = noseBase['x']!;

        // Calcular desviación lateral normalizada
        final mouthWidth = _euclideanDistance(leftMouth, rightMouth);
        if (mouthWidth > 0) {
          final lateralDeviation = (mouthCenterX - noseCenterX).abs() / mouthWidth;

          // Combinar ambos métodos (promedio ponderado)
          final combinedAsymmetry = (distanceAsymmetry * 0.6) + (lateralDeviation * 0.4);

          print('👄 Asimetría boca - Distancia: ${(distanceAsymmetry * 100).toStringAsFixed(1)}%, Desviación: ${(lateralDeviation * 100).toStringAsFixed(1)}%');

          return combinedAsymmetry.clamp(0.0, 1.0);
        }
      }

      return distanceAsymmetry;
    } catch (e) {
      print('❌ Error en calculateMouthAsymmetry: $e');
      return 0.0;
    }
  }

  /// Calcula el déficit de cierre ocular - Detecta si hay debilidad o incapacidad de cerrar el ojo
  static double calculateEyeClosureDeficit(Map<String, dynamic> landmarks) {
    try {
      // Calcular EAR (Eye Aspect Ratio) para ambos ojos
      final earLeft = calculateEAR(landmarks, true);
      final earRight = calculateEAR(landmarks, false);

      print('📊 EAR Izquierdo: $earLeft, EAR Derecho: $earRight');

      // Calcular la diferencia absoluta entre ambos ojos
      final earDiff = (earLeft - earRight).abs();

      // Calcular el promedio de apertura
      final avgEAR = (earLeft + earRight) / 2;

      if (avgEAR < 0.01) return 0.0; // Evitar división por cero

      // CORRECCIÓN PRINCIPAL: El déficit ocular debe detectar DIFERENCIAS significativas
      // entre ambos ojos, no la apertura absoluta

      // Diferencia relativa respecto al promedio
      final relativeDeficit = earDiff / avgEAR;

      // Normalizar a escala 0-1 con umbrales clínicos:
      // - < 0.15: Normal (menos del 15% de diferencia)
      // - 0.15-0.30: Leve déficit
      // - 0.30-0.50: Moderado déficit
      // - > 0.50: Severo déficit

      double deficit = 0.0;

      if (relativeDeficit < 0.15) {
        // Normal - mínimo déficit
        deficit = relativeDeficit * 0.3; // Máximo 0.045
      } else if (relativeDeficit < 0.30) {
        // Leve - mapear 0.15-0.30 a 0.05-0.35
        deficit = 0.05 + (relativeDeficit - 0.15) * 2.0;
      } else if (relativeDeficit < 0.50) {
        // Moderado - mapear 0.30-0.50 a 0.35-0.70
        deficit = 0.35 + (relativeDeficit - 0.30) * 1.75;
      } else {
        // Severo - mapear > 0.50 a 0.70-1.0
        deficit = 0.70 + min(0.30, (relativeDeficit - 0.50) * 0.6);
      }

      print('📈 Déficit ocular calculado: ${(deficit * 100).toStringAsFixed(1)}%');

      return deficit.clamp(0.0, 1.0);
    } catch (e) {
      print('❌ Error en calculateEyeClosureDeficit: $e');
      return 0.0;
    }
  }

  /// Calcula el EAR (Eye Aspect Ratio) - Ratio que indica qué tan abierto está el ojo
  /// Valores típicos: 0.2-0.4 = ojo abierto, < 0.15 = ojo cerrado
  static double calculateEAR(Map<String, dynamic> landmarks, bool isLeft) {
    try {
      final String upperKey = isLeft ? 'leftEyeUpper' : 'rightEyeUpper';
      final String lowerKey = isLeft ? 'leftEyeLower' : 'rightEyeLower';
      final String eyeKey = isLeft ? 'leftEye' : 'rightEye';

      final upper = landmarks[upperKey] as Map<String, double>?;
      final lower = landmarks[lowerKey] as Map<String, double>?;
      final eye = landmarks[eyeKey] as Map<String, double>?;

      if (upper == null || lower == null || eye == null) {
        return 0.3; // Valor por defecto para ojo abierto
      }

      // CORRECCIÓN CRÍTICA: Calcular el ancho horizontal del ojo correctamente
      // Usamos la coordenada X del ojo como referencia central
      // y calculamos un ancho estimado basado en proporciones faciales

      // Distancia vertical entre párpado superior e inferior
      final verticalDist = _euclideanDistance(upper, lower);

      // Para el ancho horizontal, usamos la distancia entre las comisuras del ojo
      // Si no tenemos esos landmarks, usamos una proporción estándar (3:1)
      // Un ojo humano típico tiene una proporción ancho:alto de aproximadamente 3:1

      // Obtener referencia de ancho facial para normalizar
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;

      double horizontalDist;
      if (leftMouth != null && rightMouth != null) {
        // Usar el ancho de la boca como referencia (aprox 2x el ancho del ojo)
        final mouthWidth = _euclideanDistance(leftMouth, rightMouth);
        horizontalDist = mouthWidth / 2.5; // Estimación del ancho del ojo
      } else {
        // Fallback: usar proporción estándar
        horizontalDist = verticalDist * 3.0;
      }

      if (horizontalDist < 0.01) return 0.3; // Evitar división por cero

      // EAR = altura del ojo / ancho del ojo
      final ear = verticalDist / horizontalDist;

      // Normalizar a rangos clínicos esperados
      // Ojos completamente abiertos: ~0.25-0.40
      // Ojos semi-cerrados: ~0.10-0.25
      // Ojos cerrados: < 0.10
      return ear.clamp(0.0, 0.6);
    } catch (e) {
      print('❌ Error en calculateEAR: $e');
      return 0.3; // Valor por defecto
    }
  }

  /// Calcula la asimetría de las cejas - Detecta diferencias en elevación
  static double calculateEyebrowAsymmetry(Map<String, dynamic> landmarks) {
    try {
      final leftBrow = landmarks['leftEyebrow'] as Map<String, double>?;
      final rightBrow = landmarks['rightEyebrow'] as Map<String, double>?;
      final leftEye = landmarks['leftEye'] as Map<String, double>?;
      final rightEye = landmarks['rightEye'] as Map<String, double>?;

      if (leftBrow == null || rightBrow == null || leftEye == null || rightEye == null) {
        return 0.0;
      }

      // Calcular la elevación de cada ceja respecto a su ojo
      // En coordenadas de imagen, Y menor = más arriba
      final leftElevation = (leftEye['y']! - leftBrow['y']!).abs();
      final rightElevation = (rightEye['y']! - rightBrow['y']!).abs();

      if (leftElevation == 0 || rightElevation == 0) return 0.0;

      // Calcular la diferencia relativa
      final asymmetry = (leftElevation - rightElevation).abs() / max(leftElevation, rightElevation);

      print('🤨 Asimetría cejas - Izq: ${leftElevation.toStringAsFixed(1)}, Der: ${rightElevation.toStringAsFixed(1)}, Dif: ${(asymmetry * 100).toStringAsFixed(1)}%');

      return asymmetry.clamp(0.0, 1.0);
    } catch (e) {
      print('❌ Error en calculateEyebrowAsymmetry: $e');
      return 0.0;
    }
  }

  /// Calcula la asimetría del pliegue nasolabial - Detecta diferencias en profundidad
  static double calculateNasolabialFoldAsymmetry(Map<String, dynamic> landmarks) {
    try {
      final leftCheek = landmarks['leftCheek'] as Map<String, double>?;
      final rightCheek = landmarks['rightCheek'] as Map<String, double>?;
      final noseBase = landmarks['noseBase'] as Map<String, double>?;
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;

      if (leftCheek == null || rightCheek == null || noseBase == null ||
          leftMouth == null || rightMouth == null) {
        return 0.0;
      }

      // Calcular la profundidad del pliegue en ambos lados
      final leftDepth = _calculateFoldDepth(noseBase, leftCheek, leftMouth);
      final rightDepth = _calculateFoldDepth(noseBase, rightCheek, rightMouth);

      if (leftDepth == 0 || rightDepth == 0) return 0.0;

      final asymmetry = (leftDepth - rightDepth).abs() / max(leftDepth, rightDepth);

      print('👃 Pliegue nasolabial - Izq: ${leftDepth.toStringAsFixed(1)}, Der: ${rightDepth.toStringAsFixed(1)}, Dif: ${(asymmetry * 100).toStringAsFixed(1)}%');

      return asymmetry.clamp(0.0, 1.0);
    } catch (e) {
      print('❌ Error en calculateNasolabialFoldAsymmetry: $e');
      return 0.0;
    }
  }

  /// Calcula el MAR (Mouth Aspect Ratio)
  static double calculateMAR(Map<String, dynamic> landmarks) {
    try {
      final upperLip = landmarks['upperLip'] as Map<String, double>?;
      final lowerLip = landmarks['lowerLip'] as Map<String, double>?;
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;

      if (upperLip == null || lowerLip == null || leftMouth == null || rightMouth == null) {
        return 0.0;
      }

      final verticalDist = _euclideanDistance(upperLip, lowerLip);
      final horizontalDist = _euclideanDistance(leftMouth, rightMouth);

      if (horizontalDist == 0) return 0.0;

      return verticalDist / horizontalDist;
    } catch (e) {
      return 0.0;
    }
  }

  /// Calcula la simetría de las comisuras labiales
  static double calculateLipCornerSymmetry(Map<String, dynamic> landmarks) {
    try {
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;
      final upperLip = landmarks['upperLip'] as Map<String, double>?;

      if (leftMouth == null || rightMouth == null || upperLip == null) {
        return 0.0;
      }

      final leftAngle = _calculateAngle(upperLip, leftMouth);
      final rightAngle = _calculateAngle(upperLip, rightMouth);

      return (leftAngle - rightAngle).abs() / 180.0; // Normalizar a 0-1
    } catch (e) {
      return 0.0;
    }
  }

  /// Calcula la diferencia de elevación de cejas
  static double calculateEyebrowElevationDiff(Map<String, dynamic> landmarks) {
    try {
      final leftBrowInner = landmarks['leftEyebrowInner'] as Map<String, double>?;
      final rightBrowInner = landmarks['rightEyebrowInner'] as Map<String, double>?;
      final noseBase = landmarks['noseBase'] as Map<String, double>?;

      if (leftBrowInner == null || rightBrowInner == null || noseBase == null) {
        return 0.0;
      }

      final leftHeight = (noseBase['y']! - leftBrowInner['y']!).abs();
      final rightHeight = (noseBase['y']! - rightBrowInner['y']!).abs();

      if (leftHeight == 0 || rightHeight == 0) return 0.0;

      return (leftHeight - rightHeight).abs() / max(leftHeight, rightHeight);
    } catch (e) {
      return 0.0;
    }
  }

  /// Calcula el score general de asimetría con pesos ajustados
  static double calculateOverallAsymmetry(Map<String, double> metrics) {
    // PESOS AJUSTADOS basados en la importancia clínica según House-Brackmann
    const weights = {
      'mouth_asymmetry': 0.28,          // Mayor importancia - indicador principal
      'eye_closure_deficit': 0.28,      // Igual importancia - crítico para diagnóstico
      'eyebrow_asymmetry': 0.18,        // Moderada importancia
      'nasolabial_fold': 0.16,          // Moderada importancia
      'lip_corner_symmetry': 0.10,      // Menor importancia - indicador secundario
    };

    double totalScore = 0.0;
    double totalWeight = 0.0;

    print('\n📊 === ANÁLISIS DE MÉTRICAS FACIALES ===');
    for (final entry in weights.entries) {
      if (metrics.containsKey(entry.key)) {
        final value = metrics[entry.key]!;
        final weightedValue = value * entry.value;
        totalScore += weightedValue;
        totalWeight += entry.value;

        print('  ${entry.key}: ${(value * 100).toStringAsFixed(1)}% (peso: ${(entry.value * 100).toStringAsFixed(0)}%) → contribución: ${(weightedValue * 100).toStringAsFixed(1)}%');
      }
    }

    if (totalWeight == 0) return 0.0;

    final finalScore = totalScore / totalWeight;
    print('  Score Total: ${(finalScore * 100).toStringAsFixed(1)}%');
    print('=====================================\n');

    return finalScore;
  }

  /// Clasifica el grado de parálisis según House-Brackmann con umbrales clínicos
  static HouseBrackmannGrade classifyGrade(double asymmetryScore) {
    // UMBRALES BASADOS EN CRITERIOS CLÍNICOS
    // Grado I: Función normal en todas las áreas
    // Grado II: Debilidad leve, apenas perceptible
    // Grado III: Diferencia obvia pero no desfigurante
    // Grado IV: Debilidad obvia y/o asimetría desfigurante
    // Grado V: Apenas movimiento perceptible
    // Grado VI: Sin movimiento

    HouseBrackmannGrade grade;

    if (asymmetryScore < 0.10) {
      grade = HouseBrackmannGrade.I;   // Normal - < 10% asimetría
    } else if (asymmetryScore < 0.25) {
      grade = HouseBrackmannGrade.II;  // Leve - 10-25% asimetría
    } else if (asymmetryScore < 0.40) {
      grade = HouseBrackmannGrade.III; // Moderado - 25-40% asimetría
    } else if (asymmetryScore < 0.60) {
      grade = HouseBrackmannGrade.IV;  // Moderado-Severo - 40-60% asimetría
    } else if (asymmetryScore < 0.80) {
      grade = HouseBrackmannGrade.V;   // Severo - 60-80% asimetría
    } else {
      grade = HouseBrackmannGrade.VI;  // Total - > 80% asimetría
    }

    print('🏥 Clasificación House-Brackmann: Grado ${grade.index + 1} (${(asymmetryScore * 100).toStringAsFixed(1)}% asimetría)');

    return grade;
  }

  /// Determina el lado afectado
  static String determineSide(Map<String, double> metrics, Map<String, dynamic> landmarks) {
    try {
      // Analizar múltiples indicadores
      int leftScore = 0;
      int rightScore = 0;

      // 1. Análisis de ojos (EAR)
      final earLeft = metrics['ear_left'] ?? 0.0;
      final earRight = metrics['ear_right'] ?? 0.0;

      if ((earLeft - earRight).abs() > 0.05) {
        if (earLeft < earRight) {
          leftScore += 2; // Ojo izquierdo más cerrado
        } else {
          rightScore += 2;
        }
      }

      // 2. Análisis de boca
      final leftMouth = landmarks['leftMouth'] as Map<String, double>?;
      final rightMouth = landmarks['rightMouth'] as Map<String, double>?;
      final noseBase = landmarks['noseBase'] as Map<String, double>?;

      if (leftMouth != null && rightMouth != null && noseBase != null) {
        final distLeft = _euclideanDistance(leftMouth, noseBase);
        final distRight = _euclideanDistance(rightMouth, noseBase);

        if ((distLeft - distRight).abs() > 5.0) {
          if (distLeft < distRight) {
            leftScore += 2; // Lado izquierdo más cercano = más caído
          } else {
            rightScore += 2;
          }
        }

        // Analizar altura de las comisuras
        if ((leftMouth['y']! - rightMouth['y']!).abs() > 5.0) {
          if (leftMouth['y']! > rightMouth['y']!) {
            leftScore++; // Comisura izquierda más baja
          } else {
            rightScore++;
          }
        }
      }

      // 3. Análisis de cejas
      final leftBrow = landmarks['leftEyebrow'] as Map<String, double>?;
      final rightBrow = landmarks['rightEyebrow'] as Map<String, double>?;
      final leftEye = landmarks['leftEye'] as Map<String, double>?;
      final rightEye = landmarks['rightEye'] as Map<String, double>?;

      if (leftBrow != null && rightBrow != null && leftEye != null && rightEye != null) {
        final leftElevation = (leftEye['y']! - leftBrow['y']!).abs();
        final rightElevation = (rightEye['y']! - rightBrow['y']!).abs();

        if ((leftElevation - rightElevation).abs() > 5.0) {
          if (leftElevation < rightElevation) {
            leftScore++; // Ceja izquierda menos elevada
          } else {
            rightScore++;
          }
        }
      }

      // Determinar resultado
      if (leftScore > rightScore + 1) {
        return 'left';
      } else if (rightScore > leftScore + 1) {
        return 'right';
      } else if (leftScore > 0 && rightScore > 0) {
        return 'bilateral';
      } else {
        return 'none';
      }
    } catch (e) {
      print('❌ Error determinando lado afectado: $e');
      return 'none';
    }
  }

  /// Calcula la confianza del análisis
  static double calculateConfidence(Map<String, double> metrics) {
    // Factores que afectan la confianza:
    // 1. Consistencia entre métricas
    // 2. Valores dentro de rangos esperados
    // 3. Disponibilidad de métricas clave

    double confidence = 1.0;

    // Verificar métricas clave disponibles
    final requiredMetrics = ['mouth_asymmetry', 'eye_closure_deficit', 'eyebrow_asymmetry'];
    int availableMetrics = 0;
    for (var key in requiredMetrics) {
      if (metrics.containsKey(key) && metrics[key]! > 0) {
        availableMetrics++;
      }
    }
    confidence *= (availableMetrics / requiredMetrics.length);

    // Penalizar valores extremos (posibles errores de detección)
    for (var value in metrics.values) {
      if (value > 0.95) {
        confidence *= 0.8; // Valor sospechosamente alto
      }
    }

    // Verificar consistencia (varianza entre métricas)
    if (metrics.length >= 3) {
      final values = metrics.values.toList();
      final mean = values.reduce((a, b) => a + b) / values.length;
      final variance = values.map((v) => pow(v - mean, 2)).reduce((a, b) => a + b) / values.length;

      // Alta varianza = baja confianza
      if (variance > 0.15) {
        confidence *= 0.85;
      }
    }

    return confidence.clamp(0.0, 1.0);
  }

  // ==================== Funciones auxiliares ====================

  /// Calcula la distancia euclidiana entre dos puntos
  static double _euclideanDistance(Map<String, double> p1, Map<String, double> p2) {
    final dx = p1['x']! - p2['x']!;
    final dy = p1['y']! - p2['y']!;
    return sqrt(dx * dx + dy * dy);
  }

  /// Calcula la profundidad del pliegue nasolabial
  static double _calculateFoldDepth(
    Map<String, double> noseBase,
    Map<String, double> cheek,
    Map<String, double> mouth,
  ) {
    // Calcular la distancia perpendicular desde la mejilla a la línea nariz-boca
    final lineLength = _euclideanDistance(noseBase, mouth);
    if (lineLength == 0) return 0.0;

    // Usar fórmula de distancia punto-línea
    final area = ((mouth['x']! - noseBase['x']!) * (noseBase['y']! - cheek['y']!) -
            (noseBase['x']! - cheek['x']!) * (mouth['y']! - noseBase['y']!))
        .abs();

    return area / lineLength;
  }

  /// Calcula el ángulo entre dos puntos
  static double _calculateAngle(Map<String, double> p1, Map<String, double> p2) {
    final dx = p2['x']! - p1['x']!;
    final dy = p2['y']! - p1['y']!;
    return atan2(dy, dx) * 180 / pi;
  }
}

