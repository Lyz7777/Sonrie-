import 'dart:async';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../models/facial_analysis_result.dart';
import '../models/house_brackmann_grade.dart';
import '../utils/facial_metrics.dart';

class FacialAnalyzerService {
  static final FacialAnalyzerService _instance = FacialAnalyzerService._();
  FacialAnalyzerService._();
  factory FacialAnalyzerService() => _instance;

  late FaceDetector _faceDetector;
  bool _initialized = false;
  final List<FacialAnalysisResult> _history = [];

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

  Future<FacialAnalysisResult> analyzeFace(InputImage image) async {
    if (!_initialized) await init();

    final faces = await _faceDetector.processImage(image);

    if (faces.isEmpty) {
      throw Exception('No se detectó ningún rostro en la imagen');
    }

    if (faces.length > 1) {
      throw Exception('Se detectaron múltiples rostros. Por favor, captura solo tu rostro');
    }

    final face = faces.first;
    final landmarks = _extractLandmarks(face);

    // Calcular métricas individuales
    final metrics = <String, double>{
      'mouth_asymmetry': FacialMetrics.calculateMouthAsymmetry(landmarks),
      'eye_closure_deficit': FacialMetrics.calculateEyeClosureDeficit(landmarks),
      'eyebrow_asymmetry': FacialMetrics.calculateEyebrowAsymmetry(landmarks),
      'nasolabial_fold': FacialMetrics.calculateNasolabialFoldAsymmetry(landmarks),
    };

    // Calcular score global
    final asymmetryScore = FacialMetrics.calculateOverallAsymmetry(metrics);

    // Clasificar según House-Brackmann
    final grade = FacialMetrics.classifyGrade(asymmetryScore);

    // Determinar lado afectado
    final affectedSide = FacialMetrics.determineSide(metrics, landmarks);

    // Calcular confianza
    final confidence = FacialMetrics.calculateConfidence(metrics);

    // Detectar características específicas
    final detectedFeatures = _detectFeatures(metrics, face);

    // Validar si es parálisis genuina
    final isGenuine = _validateGenuineParalysis(
      asymmetryScore,
      metrics,
    );

    final result = FacialAnalysisResult(
      grade: grade,
      asymmetryScore: asymmetryScore,
      metrics: metrics,
      affectedSide: affectedSide,
      isGenuineParalysis: isGenuine,
      confidence: confidence,
      detectedFeatures: detectedFeatures,
    );

    _history.add(result);
    return result;
  }

  Map<String, dynamic> _extractLandmarks(Face face) {
    final landmarks = <String, dynamic>{};

    // Extraer landmarks principales
    if (face.landmarks[FaceLandmarkType.leftMouth] != null) {
      final point = face.landmarks[FaceLandmarkType.leftMouth]!.position;
      landmarks['leftMouth'] = {'x': point.x.toDouble(), 'y': point.y.toDouble()};
    }

    if (face.landmarks[FaceLandmarkType.rightMouth] != null) {
      final point = face.landmarks[FaceLandmarkType.rightMouth]!.position;
      landmarks['rightMouth'] = {'x': point.x.toDouble(), 'y': point.y.toDouble()};
    }

    if (face.landmarks[FaceLandmarkType.bottomMouth] != null) {
      final point = face.landmarks[FaceLandmarkType.bottomMouth]!.position;
      landmarks['bottomMouth'] = {'x': point.x.toDouble(), 'y': point.y.toDouble()};
    }

    if (face.landmarks[FaceLandmarkType.noseBase] != null) {
      final point = face.landmarks[FaceLandmarkType.noseBase]!.position;
      landmarks['noseTip'] = {'x': point.x.toDouble(), 'y': point.y.toDouble()};
    }

    // Ojos
    if (face.landmarks[FaceLandmarkType.leftEye] != null) {
      final point = face.landmarks[FaceLandmarkType.leftEye]!.position;
      landmarks['leftEye'] = {
        'x': point.x.toDouble(),
        'y': point.y.toDouble(),
        'height': 10.0, // Estimación
      };
    }

    if (face.landmarks[FaceLandmarkType.rightEye] != null) {
      final point = face.landmarks[FaceLandmarkType.rightEye]!.position;
      landmarks['rightEye'] = {
        'x': point.x.toDouble(),
        'y': point.y.toDouble(),
        'height': 10.0, // Estimación
      };
    }

    // Cejas
    if (face.landmarks[FaceLandmarkType.leftEye] != null) {
      final eyePoint = face.landmarks[FaceLandmarkType.leftEye]!.position;
      landmarks['leftEyebrow'] = {
        'x': eyePoint.x.toDouble(),
        'y': (eyePoint.y - 20).toDouble(),
      };
    }

    if (face.landmarks[FaceLandmarkType.rightEye] != null) {
      final eyePoint = face.landmarks[FaceLandmarkType.rightEye]!.position;
      landmarks['rightEyebrow'] = {
        'x': eyePoint.x.toDouble(),
        'y': (eyePoint.y - 20).toDouble(),
      };
    }

    landmarks['nasion'] = {'x': 0.0, 'y': 0.0};

    return landmarks;
  }

  List<String> _detectFeatures(Map<String, double> metrics, Face face) {
    final features = <String>[];

    if (metrics['eye_closure_deficit']! > 0.25) {
      features.add('Lagoftalmos (dificultad para cerrar el ojo)');
    }

    if (metrics['mouth_asymmetry']! > 0.30) {
      features.add('Asimetría de comisuras labiales');
    }

    if (metrics['eyebrow_asymmetry']! > 0.25) {
      features.add('Elevación de cejas asimétrica');
    }

    if (face.smilingProbability != null && face.smilingProbability! < 0.3) {
      features.add('Sonrisa limitada o ausente');
    }

    if (features.isEmpty) {
      features.add('No se detectaron características de parálisis');
    }

    return features;
  }

  bool _validateGenuineParalysis(
    double currentAsymmetry,
    Map<String, double> metrics,
  ) {
    // Si no hay historial suficiente, asumir que es genuino si hay asimetría significativa
    if (_history.length < 5) {
      return currentAsymmetry > 0.08;
    }

    // Analizar historial reciente (últimos 30 segundos)
    final recentHistory = _history
        .where((r) => DateTime.now().difference(r.timestamp).inSeconds < 30)
        .toList();

    if (recentHistory.length < 3) {
      return currentAsymmetry > 0.08;
    }

    // Calcular variabilidad
    final asymmetryValues = recentHistory.map((r) => r.asymmetryScore).toList();
    final avgAsymmetry = asymmetryValues.reduce((a, b) => a + b) / asymmetryValues.length;

    double variance = 0;
    for (final value in asymmetryValues) {
      variance += (value - avgAsymmetry) * (value - avgAsymmetry);
    }
    variance /= asymmetryValues.length;
    final stdDev = variance > 0 ? variance : 0;

    // Parálisis genuina: baja variabilidad (stdDev < 0.05)
    // Mueca/gesto: alta variabilidad (stdDev > 0.12)
    if (stdDev > 0.12) return false;

    // Verificar consistencia del lado afectado
    final sideChanges = _countSideChanges(recentHistory);
    if (sideChanges > 2) return false;

    // Asimetría mínima sostenida
    if (avgAsymmetry < 0.08) return false;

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

  Future<void> dispose() async {
    await _faceDetector.close();
    _initialized = false;
  }
}

