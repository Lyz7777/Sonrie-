import 'dart:async';
import 'dart:math';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/facial_analysis_result.dart';
import '../utils/facial_metrics.dart';
import 'storage_service.dart';

class FacialAnalyzerService {
  static final FacialAnalyzerService _instance = FacialAnalyzerService._();
  FacialAnalyzerService._();
  factory FacialAnalyzerService() => _instance;

  late FaceDetector _faceDetector;
  bool _initialized = false;
  final List<FacialAnalysisResult> _history = [];
  final List<FacialAnalysisResult> _references = [];

  Future<void> init() async {
    if (_initialized) return;

    _faceDetector = FaceDetector(
      options: FaceDetectorOptions(
        enableLandmarks: true,
        enableClassification: true,
        enableTracking: true,
        enableContours: true,
      ),
    );

    _initialized = true;
  }

  // Cambiado para devolver el resultado analizado (sin añadir al history)
  Future<FacialAnalysisResult> addReferenceFromImage(InputImage image, {String? label, String? imageUrl}) async {
    final result = await analyzeFace(image, addToHistory: false);
    final ref = result.copyWith(label: label ?? 'reference_${DateTime.now().millisecondsSinceEpoch}', imageUrl: imageUrl);
    _references.add(ref);
    return ref;
  }

  // Nuevo: aceptar una ruta de archivo local, subirla y crear referencia
  Future<FacialAnalysisResult> addReferenceFromFile(String filePath, {required String userId, String? label}) async {
    // subir imagen a storage y obtener URL pública
    final publicUrl = await StorageService().uploadDiagnosisPhoto(userId: userId, filePath: filePath);
    // crear InputImage desde la ruta local y analizar
    final inputImage = InputImage.fromFilePath(filePath);
    final result = await analyzeFace(inputImage, addToHistory: false);
    final ref = result.copyWith(label: label ?? 'reference_${DateTime.now().millisecondsSinceEpoch}', imageUrl: publicUrl);
    _references.add(ref);
    return ref;
  }

  // Listar referencias en memoria
  List<FacialAnalysisResult> listReferences() => List.unmodifiable(_references);

  // Eliminar referencia por imageUrl (si se subió) y quitar del listado
  Future<void> removeReferenceByImageUrl(String imageUrl) async {
    try {
      await StorageService().deletePhoto(imageUrl);
    } catch (e) {
      // continuar aún si falla la eliminación remota
      print('Error eliminando imagen remota: $e');
    }
    _references.removeWhere((r) => r.imageUrl == imageUrl);
  }

  Future<FacialAnalysisResult> analyzeFace(InputImage image, {bool addToHistory = true}) async {
    if (!_initialized) await init();

    final faces = await _faceDetector.processImage(image);

    if (faces.isEmpty) {
      throw Exception('No se detectó ningún rostro en la imagen');
    }

    if (faces.length > 1) {
      throw Exception('Se detectaron múltiples rostros. Por favor, captura solo tu rostro');
    }

    final face = faces.first;

    // Validar calidad básica de la imagen/rostro
    final qualityIssue = _validateImageQuality(face, image);
    if (qualityIssue != null) {
      throw Exception('Calidad de imagen insuficiente: $qualityIssue');
    }

    final landmarks = _extractLandmarks(face);

    // Métricas individuales existentes
    final metrics = <String, double>{
      'mouth_asymmetry': FacialMetrics.calculateMouthAsymmetry(landmarks),
      'eye_closure_deficit': FacialMetrics.calculateEyeClosureDeficit(landmarks),
      'eyebrow_asymmetry': FacialMetrics.calculateEyebrowAsymmetry(landmarks),
      'nasolabial_fold': FacialMetrics.calculateNasolabialFoldAsymmetry(landmarks),
    };

    // Métricas nuevas y más profundas
    final earLeft = _calculateEAR(face, left: true);
    final earRight = _calculateEAR(face, left: false);
    final mar = _calculateMAR(face);
    final lipCornerSymmetry = _calculateLipCornerSymmetry(landmarks);
    final eyebrowElevationDiff = _calculateEyebrowElevationDiff(landmarks);

    metrics['ear_left'] = earLeft;
    metrics['ear_right'] = earRight;
    metrics['mar'] = mar;
    metrics['lip_corner_symmetry'] = lipCornerSymmetry;
    metrics['eyebrow_elevation_diff'] = eyebrowElevationDiff;

    // Pose
    final poseYaw = face.headEulerAngleY ?? 0.0;
    final posePitch = face.headEulerAngleX ?? 0.0;
    final poseRoll = face.headEulerAngleZ ?? 0.0;
    metrics['pose_yaw'] = poseYaw.abs();
    metrics['pose_pitch'] = posePitch.abs();
    metrics['pose_roll'] = poseRoll.abs();

    // Tamaño relativo del rostro (face box / image dimensions si están disponibles)
    final faceSizeRatio = _estimateFaceSizeRatio(face, image);
    metrics['face_size_ratio'] = faceSizeRatio;

    // Calcular score global con más entradas
    final asymmetryScore = FacialMetrics.calculateOverallAsymmetry(metrics);

    // Clasificar según House-Brackmann
    final grade = FacialMetrics.classifyGrade(asymmetryScore);

    // Determinar lado afectado
    final affectedSide = FacialMetrics.determineSide(metrics, landmarks);

    // Calcular confianza mejorada combinando clasificación y calidad
    final baseConfidence = FacialMetrics.calculateConfidence(metrics);
    final qualityScore = _imageQualityScore(face, image);
    final confidence = baseConfidence * qualityScore;

    // Detectar características específicas ampliadas
    final detectedFeatures = _detectFeatures(metrics, face);

    // Validar si es parálisis genuina usando historial y métricas extendidas
    final isGenuine = _validateGenuineParalysis(
      asymmetryScore,
      metrics,
    );

    // Ajuste de confianza basado en severidad y consistencia
    double adjustedConfidence = confidence;
    if (grade.index >= 4 && detectedFeatures.length >= 3) {
      // Si es grado V o VI con múltiples características, aumentar confianza
      adjustedConfidence = min(0.95, confidence * 1.15);
    } else if (grade.index >= 3 && detectedFeatures.length >= 2) {
      // Grado IV con características claras
      adjustedConfidence = min(0.90, confidence * 1.1);
    }

    final result = FacialAnalysisResult(
      grade: grade,
      asymmetryScore: asymmetryScore,
      metrics: metrics,
      affectedSide: affectedSide,
      isGenuineParalysis: isGenuine,
      confidence: adjustedConfidence,
      detectedFeatures: detectedFeatures,
      timestamp: DateTime.now(),
    );

    if (addToHistory) _history.add(result);
    return result;
  }

  Map<String, dynamic> _extractLandmarks(Face face) {
    final landmarks = <String, dynamic>{};

    // Landmarks principales (fallbacks incluidos)
    void tryAddLandmark(FaceLandmarkType type, String key) {
      final lm = face.landmarks[type];
      if (lm != null) {
        final p = lm.position;
        landmarks[key] = {'x': p.x.toDouble(), 'y': p.y.toDouble()};
      }
    }

    tryAddLandmark(FaceLandmarkType.leftMouth, 'leftMouth');
    tryAddLandmark(FaceLandmarkType.rightMouth, 'rightMouth');
    tryAddLandmark(FaceLandmarkType.bottomMouth, 'bottomMouth');
    tryAddLandmark(FaceLandmarkType.noseBase, 'noseTip');
    tryAddLandmark(FaceLandmarkType.leftEye, 'leftEye');
    tryAddLandmark(FaceLandmarkType.rightEye, 'rightEye');

    // Estimate eyebrows from eye landmarks if no direct eyebrow landmarks exist
    if (landmarks.containsKey('leftEye')) {
      final eye = landmarks['leftEye'];
      landmarks['leftEyebrow'] = {'x': eye['x'], 'y': (eye['y'] - 20).toDouble()};
    }
    if (landmarks.containsKey('rightEye')) {
      final eye = landmarks['rightEye'];
      landmarks['rightEyebrow'] = {'x': eye['x'], 'y': (eye['y'] - 20).toDouble()};
    }

    // agregar contornos si están disponibles para medidas más precisas
    try {
      final leftEyeContour = face.contours[FaceContourType.leftEye]?.points;
      final rightEyeContour = face.contours[FaceContourType.rightEye]?.points;
      if (leftEyeContour != null) landmarks['leftEyeContour'] = leftEyeContour.map((p) => {'x': p.x, 'y': p.y}).toList();
      if (rightEyeContour != null) landmarks['rightEyeContour'] = rightEyeContour.map((p) => {'x': p.x, 'y': p.y}).toList();

      final upperLipTop = face.contours[FaceContourType.upperLipTop]?.points;
      final lowerLipBottom = face.contours[FaceContourType.lowerLipBottom]?.points;
      if (upperLipTop != null) landmarks['upperLipTop'] = upperLipTop.map((p) => {'x': p.x, 'y': p.y}).toList();
      if (lowerLipBottom != null) landmarks['lowerLipBottom'] = lowerLipBottom.map((p) => {'x': p.x, 'y': p.y}).toList();
    } catch (_) {
      // no hacer nada si no hay contornos o hay error
    }

    landmarks['nasion'] = landmarks['noseTip'] ?? {'x': 0.0, 'y': 0.0};

    return landmarks;
  }

  List<String> _detectFeatures(Map<String, double> metrics, Face face) {
    final features = <String>[];

    // Análisis de ojos (más sensible)
    final eyeDeficit = metrics['eye_closure_deficit'] ?? 0.0;
    final earLeft = metrics['ear_left'] ?? 0.25;
    final earRight = metrics['ear_right'] ?? 0.25;

    if (eyeDeficit > 0.35 || (earLeft - earRight).abs() > 0.15) {
      features.add('Lagoftalmos severo - cierre ocular muy comprometido');
    } else if (eyeDeficit > 0.18 || (earLeft - earRight).abs() > 0.10) {
      features.add('Lagoftalmos moderado - cierre incompleto de párpado');
    } else if (eyeDeficit > 0.12 || (earLeft - earRight).abs() > 0.06) {
      features.add('Cierre ocular levemente asimétrico');
    }

    // Análisis de boca (más sensible y detallado)
    final mouthAsym = metrics['mouth_asymmetry'] ?? 0.0;
    final lipSymmetry = metrics['lip_corner_symmetry'] ?? 0.0;

    if (mouthAsym > 0.45 || lipSymmetry > 0.40) {
      features.add('Asimetría labial grave - comisura muy caída');
    } else if (mouthAsym > 0.28 || lipSymmetry > 0.22) {
      features.add('Asimetría labial moderada-severa');
    } else if (mouthAsym > 0.15 || lipSymmetry > 0.12) {
      features.add('Asimetría labial leve a moderada');
    }

    // Análisis de cejas y frente (más sensible)
    final browAsym = metrics['eyebrow_asymmetry'] ?? 0.0;
    final browElev = metrics['eyebrow_elevation_diff'] ?? 0.0;

    if (browAsym > 0.35 || browElev > 0.25) {
      features.add('Parálisis frontal severa - sin movimiento de frente');
    } else if (browAsym > 0.20 || browElev > 0.15) {
      features.add('Elevación de cejas muy asimétrica');
    } else if (browAsym > 0.12 || browElev > 0.10) {
      features.add('Movimiento frontal levemente limitado');
    }

    // Análisis de sonrisa
    if (face.smilingProbability != null) {
      if (face.smilingProbability! < 0.15) {
        features.add('Sonrisa ausente o muy limitada');
      } else if (face.smilingProbability! < 0.35) {
        features.add('Sonrisa limitada');
      }
    }

    // Análisis de apertura bucal (MAR)
    final mar = metrics['mar'] ?? 0.0;
    if (mar > 0.4) {
      features.add('Apertura bucal asimétrica');
    }

    // Advertencia sobre pose (solo si es extrema)
    if ((metrics['pose_yaw'] ?? 0) > 25 || (metrics['pose_pitch'] ?? 0) > 20) {
      features.add('⚠️ Postura de cabeza puede afectar precisión');
    }

    // Si no hay características detectadas
    if (features.isEmpty) {
      features.add('Simetría facial dentro de parámetros normales');
    }

    return features;
  }

  bool _validateGenuineParalysis(
      double currentAsymmetry,
      Map<String, double> metrics,
      ) {
    // Criterio 1: Umbral más bajo para detectar parálisis
    // Si la asimetría es muy alta, es definitivamente parálisis
    if (currentAsymmetry > 0.35) return true;

    // Criterio 2: Análisis de métricas individuales
    final mouthAsym = metrics['mouth_asymmetry'] ?? 0.0;
    final eyeDeficit = metrics['eye_closure_deficit'] ?? 0.0;
    final lipSymmetry = metrics['lip_corner_symmetry'] ?? 0.0;

    // Si hay asimetría significativa en al menos 2 características clave
    int affectedFeatures = 0;
    if (mouthAsym > 0.18) affectedFeatures++;
    if (eyeDeficit > 0.15) affectedFeatures++;
    if (lipSymmetry > 0.15) affectedFeatures++;
    if ((metrics['eyebrow_asymmetry'] ?? 0.0) > 0.15) affectedFeatures++;

    if (affectedFeatures >= 2) return true;

    // Criterio 3: Historial insuficiente - ser más permisivo
    if (_history.length < 5) {
      return currentAsymmetry > 0.05 && (metrics['face_size_ratio'] ?? 0) > 0.04;
    }

    // Criterio 4: Análisis de consistencia con historial reciente
    final recentHistory = _history
        .where((r) => DateTime.now().difference(r.timestamp).inSeconds < 30)
        .toList();

    if (recentHistory.length < 3) {
      return currentAsymmetry > 0.06;
    }

    final asymmetryValues = recentHistory.map((r) => r.asymmetryScore).toList();
    final avgAsymmetry = asymmetryValues.reduce((a, b) => a + b) / asymmetryValues.length;
    double variance = 0;
    for (final value in asymmetryValues) {
      variance += (value - avgAsymmetry) * (value - avgAsymmetry);
    }
    variance /= asymmetryValues.length;
    final stdDev = sqrt(variance);

    // Permitir más variabilidad si la asimetría promedio es alta
    final variabilityThreshold = avgAsymmetry > 0.3 ? 0.18 : 0.12;
    if (stdDev > variabilityThreshold) return false;

    final sideChanges = _countSideChanges(recentHistory);
    // Permitir más cambios de lado si hay bilateral o muy alta asimetría
    if (sideChanges > 3) return false;

    // Umbral más bajo para considerar parálisis
    if (avgAsymmetry < 0.05) return false;

    return true;
  }

  int _countSideChanges(List<FacialAnalysisResult> history) {
    if (history.length < 2) return 0;
    int changes = 0;
    for (int i = 1; i < history.length; i++) {
      if (history[i].affectedSide != history[i - 1].affectedSide) {
        changes++;
      }
    }
    return changes;
  }

  void clearHistory() {
    _history.clear();
  }

  void clearReferences() {
    _references.clear();
  }

  Future<void> dispose() async {
    await _faceDetector.close();
    _initialized = false;
  }

  // ----- Métodos auxiliares nuevos -----

  double _calculateEAR(Face face, {required bool left}) {
    try {
      final contourType = left ? FaceContourType.leftEye : FaceContourType.rightEye;
      final points = face.contours[contourType]?.points;
      if (points != null && points.length >= 6) {
        // calcular verticales medias y horizontal entre extremos
        final top = (points[1].y + points[2].y) / 2;
        final bottom = (points[4].y + points[5].y) / 2;
        final vertical = (bottom - top).abs();
        final leftX = points.map((p) => p.x).reduce(min);
        final rightX = points.map((p) => p.x).reduce(max);
        final horizontal = (rightX - leftX).abs();
        if (horizontal == 0) return 0.0;
        return (vertical / horizontal).toDouble();
      }
      // fallback con landmark estimado de ojo
      final lm = face.landmarks[left ? FaceLandmarkType.leftEye : FaceLandmarkType.rightEye];
      if (lm != null) {
        return 0.25; // valor por defecto estimado si no hay contorno
      }
    } catch (_) {}
    return 0.0;
  }

  double _calculateMAR(Face face) {
    try {
      final upper = face.contours[FaceContourType.upperLipTop]?.points;
      final lower = face.contours[FaceContourType.lowerLipBottom]?.points;
      if (upper != null && lower != null && upper.isNotEmpty && lower.isNotEmpty) {
        final upperY = upper.map((p) => p.y).reduce((a, b) => a + b) / upper.length;
        final lowerY = lower.map((p) => p.y).reduce((a, b) => a + b) / lower.length;
        final mouthHeight = (lowerY - upperY).abs();
        // ancho aproximado entre comisuras
        final leftCorner = face.landmarks[FaceLandmarkType.leftMouth]?.position.x ?? 0.0;
        final rightCorner = face.landmarks[FaceLandmarkType.rightMouth]?.position.x ?? 1.0;
        final width = (rightCorner - leftCorner).abs();
        if (width == 0) return 0.0;
        return mouthHeight / width;
      }
    } catch (_) {}
    return 0.0;
  }

  double _calculateLipCornerSymmetry(Map<String, dynamic> landmarks) {
    try {
      if (landmarks.containsKey('leftMouth') && landmarks.containsKey('rightMouth') && landmarks.containsKey('noseTip')) {
        final left = landmarks['leftMouth'];
        final right = landmarks['rightMouth'];
        final nose = landmarks['noseTip'];
        final leftDist = (left['y'] - nose['y']).abs();
        final rightDist = (right['y'] - nose['y']).abs();
        final denom = (leftDist + rightDist);
        if (denom == 0) return 0.0;
        return ((leftDist - rightDist).abs() / denom).toDouble();
      }
    } catch (_) {}
    return 0.0;
  }

  double _calculateEyebrowElevationDiff(Map<String, dynamic> landmarks) {
    try {
      if (landmarks.containsKey('leftEyebrow') && landmarks.containsKey('rightEyebrow') && landmarks.containsKey('leftEye') && landmarks.containsKey('rightEye')) {
        final leftEyebrowY = landmarks['leftEyebrow']['y'];
        final rightEyebrowY = landmarks['rightEyebrow']['y'];
        final leftEyeY = landmarks['leftEye']['y'];
        final rightEyeY = landmarks['rightEye']['y'];
        final leftDiff = (leftEyeY - leftEyebrowY).abs();
        final rightDiff = (rightEyeY - rightEyebrowY).abs();
        final denom = (leftDiff + rightDiff);
        if (denom == 0) return 0.0;
        return ((leftDiff - rightDiff).abs() / denom).toDouble();
      }
    } catch (_) {}
    return 0.0;
  }

  double _estimateFaceSizeRatio(Face face, InputImage image) {
    try {
      final box = face.boundingBox;
      // si la imagen tiene tamaño conocido, usar ratio; InputImage no siempre expone width/height
      // se usa heurística: relación boundingBox area / posible imagen area estimada
      final faceArea = box.width * box.height;
      // evitar usar inputImageData porque no está disponible en todas las versiones
      // estimar área de la imagen como 16 veces el área del bounding box (factor heurístico)
      final imageArea = faceArea * 16.0;
      if (imageArea == 0) return 0.0;
      return (faceArea / imageArea).clamp(0.0, 1.0).toDouble();
    } catch (_) {
      return 0.0;
    }
  }

  String? _validateImageQuality(Face face, InputImage image) {
    // Verificar pose excesiva (umbrales más permisivos)
    final yaw = face.headEulerAngleY ?? 0.0;
    final pitch = face.headEulerAngleX ?? 0.0;
    final roll = face.headEulerAngleZ ?? 0.0;
    if (yaw.abs() > 35) return 'Rotación horizontal excesiva (gire ligeramente la cabeza)';
    if (pitch.abs() > 30) return 'Inclinación vertical excesiva';
    if (roll.abs() > 30) return 'Cabeza muy inclinada';

    // Verificar tamaño del rostro en la imagen (más permisivo)
    final ratio = _estimateFaceSizeRatio(face, image);
    if (ratio < 0.02) return 'Rostro demasiado pequeño en la imagen';
    if (ratio > 0.95) return 'Rostro demasiado cercano a la cámara';

    // Verificar landmarks esenciales (al menos 3 de 4)
    int landmarkCount = 0;
    if (face.landmarks[FaceLandmarkType.leftEye] != null) landmarkCount++;
    if (face.landmarks[FaceLandmarkType.rightEye] != null) landmarkCount++;
    if (face.landmarks[FaceLandmarkType.leftMouth] != null) landmarkCount++;
    if (face.landmarks[FaceLandmarkType.rightMouth] != null) landmarkCount++;

    if (landmarkCount < 3) {
      return 'Faltan landmarks esenciales; mejore iluminación o posición';
    }

    return null;
  }

  double _imageQualityScore(Face face, InputImage image) {
    final base = 1.0;
    final yaw = (face.headEulerAngleY ?? 0.0).abs();
    final pitch = (face.headEulerAngleX ?? 0.0).abs();
    final roll = (face.headEulerAngleZ ?? 0.0).abs();
    double penalty = 0.0;
    penalty += max(0, (yaw - 5) / 50);
    penalty += max(0, (pitch - 5) / 50);
    penalty += max(0, (roll - 5) / 50);
    final ratio = _estimateFaceSizeRatio(face, image);
    if (ratio < 0.06) penalty += 0.2;
    return (base - penalty).clamp(0.0, 1.0).toDouble();
  }

  // Comparar análisis actual con referencias guardadas
  Map<String, dynamic> compareWithReferences(FacialAnalysisResult current) {
    if (_references.isEmpty) return {'bestMatch': null, 'distance': double.infinity, 'comparisons': []};

    double bestDist = double.infinity;
    FacialAnalysisResult? bestRef;
    final comparisons = <Map<String, dynamic>>[];

    for (final ref in _references) {
      final dist = _metricDistance(current.metrics, ref.metrics, keys: [
        'mouth_asymmetry',
        'eye_closure_deficit',
        'ear_left',
        'ear_right',
        'mar',
        'lip_corner_symmetry',
        'eyebrow_elevation_diff'
      ]);
      comparisons.add({'label': ref.label ?? 'ref', 'distance': dist});
      if (dist < bestDist) {
        bestDist = dist;
        bestRef = ref;
      }
    }

    return {'bestMatch': bestRef, 'distance': bestDist, 'comparisons': comparisons};
  }

  double _metricDistance(Map<String, double> a, Map<String, double> b, {required List<String> keys}) {
    double sum = 0.0;
    for (final k in keys) {
      final av = (a[k] ?? 0.0);
      final bv = (b[k] ?? 0.0);
      sum += (av - bv) * (av - bv);
    }
    return sqrt(sum);
  }
}
