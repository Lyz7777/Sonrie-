import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:typed_data';
import '../models/facial_analysis_result.dart';
import '../models/house_brackmann_grade.dart';
import '../utils/facial_metrics.dart';

/// Servicio de análisis facial para Flutter Web usando TensorFlow.js y MediaPipe
class FacialAnalyzerWebService {
  static final FacialAnalyzerWebService _instance = FacialAnalyzerWebService._();
  FacialAnalyzerWebService._();
  factory FacialAnalyzerWebService() => _instance;

  bool _initialized = false;
  final List<FacialAnalysisResult> _history = [];

  // Referencia al modelo de MediaPipe Face Mesh
  dynamic _faceMesh;

  Future<void> init() async {
    if (_initialized) return;

    try {
      // Inyectar scripts de TensorFlow.js y MediaPipe si no están cargados
      await _loadScripts();

      // Inicializar MediaPipe Face Mesh
      await _initializeFaceMesh();

      _initialized = true;
      print('FacialAnalyzerWebService inicializado correctamente');
    } catch (e) {
      print('Error al inicializar FacialAnalyzerWebService: $e');
      rethrow;
    }
  }

  Future<void> _loadScripts() async {
    // Verificar si TensorFlow.js ya está cargado
    if (js.context['tf'] == null) {
      await _injectScript('https://cdn.jsdelivr.net/npm/@tensorflow/tfjs@4.11.0/dist/tf.min.js');
    }

    // Verificar si MediaPipe Face Mesh ya está cargado
    if (js.context['faceLandmarksDetection'] == null) {
      await _injectScript('https://cdn.jsdelivr.net/npm/@tensorflow-models/face-landmarks-detection@1.0.2/dist/face-landmarks-detection.min.js');
    }
  }

  Future<void> _injectScript(String src) async {
    final completer = Completer<void>();

    final script = html.ScriptElement()
      ..src = src
      ..type = 'text/javascript';

    script.onLoad.listen((_) => completer.complete());
    script.onError.listen((e) => completer.completeError('Error cargando script: $src'));

    html.document.head?.append(script);

    return completer.future;
  }

  Future<void> _initializeFaceMesh() async {
    try {
      // Esperar a que los scripts estén disponibles
      await Future.delayed(const Duration(milliseconds: 500));

      // Crear el modelo de Face Mesh usando JavaScript interop
      await js.context.callMethod('eval', ['''
        (async function() {
          const model = faceLandmarksDetection.SupportedModels.MediaPipeFaceMesh;
          const detectorConfig = {
            runtime: 'tfjs',
            refineLandmarks: true,
            maxFaces: 1
          };
          window._faceMeshDetector = await faceLandmarksDetection.createDetector(model, detectorConfig);
          console.log('✅ MediaPipe Face Mesh inicializado');
        })()
      ''']);

      _faceMesh = js.context['_faceMeshDetector'];
      print('✅ MediaPipe Face Mesh inicializado');
    } catch (e) {
      print('❌ Error inicializando Face Mesh: $e');
      rethrow;
    }
  }

  /// Analiza un rostro desde un elemento de imagen HTML
  Future<FacialAnalysisResult> analyzeFaceFromImageElement(html.ImageElement imageElement) async {
    if (!_initialized) await init();

    try {
      // Guardar referencia temporal del elemento de imagen
      js.context['_tempAnalysisImg'] = imageElement;

      // Detectar rostros usando MediaPipe y serializar a JSON
      // Importante: usar Promise.resolve() para asegurar que se maneje correctamente
      final facesJsonPromise = js.context.callMethod('eval', ['''
        (async function() {
          try {
            const detector = window._faceMeshDetector;
            const image = window._tempAnalysisImg;
            
            if (!detector) {
              throw new Error('Detector no inicializado');
            }
            
            const faces = await detector.estimateFaces(image, {flipHorizontal: false});
            
            // Limpiar referencia temporal
            delete window._tempAnalysisImg;
            
            if (!faces || faces.length === 0) {
              return null;
            }
            
            // Serializar a JSON simple para pasar a Dart
            const face = faces[0];
            return JSON.stringify({
              keypoints: face.keypoints.map(kp => ({
                x: kp.x,
                y: kp.y,
                z: kp.z || 0,
                name: kp.name || ''
              }))
            });
          } catch (error) {
            console.error('Error en detección facial:', error);
            delete window._tempAnalysisImg;
            throw error;
          }
        })()
      ''']);

      // Esperar a que la Promise se resuelva usando then
      final completer = Completer<String?>();

      js.context['Promise'].callMethod('resolve', [facesJsonPromise]).callMethod('then', [
        js.allowInterop((result) {
          completer.complete(result as String?);
        }),
        js.allowInterop((error) {
          completer.completeError('Error en detección: $error');
        })
      ]);

      final facesJson = await completer.future;

      if (facesJson == null) {
        throw Exception('No se detectó ningún rostro en la imagen');
      }

      // Parsear JSON
      final faceData = js.context['JSON'].callMethod('parse', [facesJson]);

      // Convertir keypoints a mapa de landmarks
      final landmarks = _extractLandmarksFromKeypointsJson(faceData);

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
      final detectedFeatures = _detectFeatures(metrics);

      // Validar si es parálisis genuina
      final isGenuine = _validateGenuineParalysis(asymmetryScore, metrics);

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
    } catch (e) {
      print('Error analizando rostro: $e');
      rethrow;
    }
  }

  /// Analiza un rostro desde una URL de imagen
  Future<FacialAnalysisResult> analyzeFaceFromUrl(String imageUrl) async {
    final completer = Completer<FacialAnalysisResult>();

    final img = html.ImageElement()
      ..crossOrigin = 'anonymous'
      ..src = imageUrl;

    img.onLoad.listen((_) async {
      try {
        final result = await analyzeFaceFromImageElement(img);
        completer.complete(result);
      } catch (e) {
        completer.completeError(e);
      }
    });

    img.onError.listen((e) {
      completer.completeError('Error cargando imagen: $imageUrl');
    });

    return completer.future;
  }

  /// Extrae landmarks desde los keypoints serializados en JSON
  Map<String, dynamic> _extractLandmarksFromKeypointsJson(dynamic faceData) {
    final landmarks = <String, dynamic>{};

    try {
      // Obtener el array de keypoints desde el objeto parseado
      final keypointsObj = faceData as js.JsObject;
      final keypointsArray = keypointsObj['keypoints'];

      // Convertir a lista de mapas
      final keypointsList = <Map<String, double>>[];
      final length = js.context['Object'].callMethod('keys', [keypointsArray]).length;

      for (int i = 0; i < length; i++) {
        final kp = (keypointsArray as js.JsObject)[i.toString()];
        if (kp != null) {
          final kpObj = kp as js.JsObject;
          keypointsList.add({
            'x': (kpObj['x'] as num).toDouble(),
            'y': (kpObj['y'] as num).toDouble(),
            'z': ((kpObj['z'] as num?) ?? 0).toDouble(),
          });
        }
      }

      // Boca
      landmarks['leftMouth'] = _getKeypointFromList(keypointsList, 61);
      landmarks['rightMouth'] = _getKeypointFromList(keypointsList, 291);
      landmarks['upperLip'] = _getKeypointFromList(keypointsList, 13);
      landmarks['lowerLip'] = _getKeypointFromList(keypointsList, 14);

      // Ojos
      landmarks['leftEye'] = _getKeypointFromList(keypointsList, 33);
      landmarks['rightEye'] = _getKeypointFromList(keypointsList, 263);
      landmarks['leftEyeUpper'] = _getKeypointFromList(keypointsList, 159);
      landmarks['rightEyeUpper'] = _getKeypointFromList(keypointsList, 386);
      landmarks['leftEyeLower'] = _getKeypointFromList(keypointsList, 145);
      landmarks['rightEyeLower'] = _getKeypointFromList(keypointsList, 374);

      // Cejas
      landmarks['leftEyebrow'] = _getKeypointFromList(keypointsList, 70);
      landmarks['rightEyebrow'] = _getKeypointFromList(keypointsList, 300);
      landmarks['leftEyebrowInner'] = _getKeypointFromList(keypointsList, 107);
      landmarks['rightEyebrowInner'] = _getKeypointFromList(keypointsList, 336);

      // Nariz
      landmarks['noseBase'] = _getKeypointFromList(keypointsList, 1);
      landmarks['noseTip'] = _getKeypointFromList(keypointsList, 4);

      // Mejillas
      landmarks['leftCheek'] = _getKeypointFromList(keypointsList, 205);
      landmarks['rightCheek'] = _getKeypointFromList(keypointsList, 425);

    } catch (e) {
      print('⚠️ Error extrayendo landmarks desde JSON: $e');
    }

    return landmarks;
  }

  Map<String, double> _getKeypointFromList(List<Map<String, double>> keypoints, int index) {
    try {
      if (index < keypoints.length) {
        return keypoints[index];
      }
      return {'x': 0.0, 'y': 0.0, 'z': 0.0};
    } catch (e) {
      return {'x': 0.0, 'y': 0.0, 'z': 0.0};
    }
  }

  /// Extrae landmarks desde los keypoints de MediaPipe
  Map<String, dynamic> _extractLandmarksFromKeypoints(dynamic keypoints) {
    final landmarks = <String, dynamic>{};

    // MediaPipe Face Mesh tiene 468 keypoints
    // Índices importantes para análisis de parálisis facial:
    // Boca: 61, 291, 13, 14, 17, 0, 37, 267
    // Ojos: 33, 263, 159, 386, 145, 374
    // Cejas: 70, 300, 107, 336

    try {
      // Boca
      landmarks['leftMouth'] = _getKeypointCoords(keypoints, 61);
      landmarks['rightMouth'] = _getKeypointCoords(keypoints, 291);
      landmarks['upperLip'] = _getKeypointCoords(keypoints, 13);
      landmarks['lowerLip'] = _getKeypointCoords(keypoints, 14);

      // Ojos
      landmarks['leftEye'] = _getKeypointCoords(keypoints, 33);
      landmarks['rightEye'] = _getKeypointCoords(keypoints, 263);
      landmarks['leftEyeUpper'] = _getKeypointCoords(keypoints, 159);
      landmarks['rightEyeUpper'] = _getKeypointCoords(keypoints, 386);
      landmarks['leftEyeLower'] = _getKeypointCoords(keypoints, 145);
      landmarks['rightEyeLower'] = _getKeypointCoords(keypoints, 374);

      // Cejas
      landmarks['leftEyebrow'] = _getKeypointCoords(keypoints, 70);
      landmarks['rightEyebrow'] = _getKeypointCoords(keypoints, 300);
      landmarks['leftEyebrowInner'] = _getKeypointCoords(keypoints, 107);
      landmarks['rightEyebrowInner'] = _getKeypointCoords(keypoints, 336);

      // Nariz
      landmarks['noseBase'] = _getKeypointCoords(keypoints, 1);
      landmarks['noseTip'] = _getKeypointCoords(keypoints, 4);

      // Mejillas
      landmarks['leftCheek'] = _getKeypointCoords(keypoints, 205);
      landmarks['rightCheek'] = _getKeypointCoords(keypoints, 425);

    } catch (e) {
      print('⚠️ Error extrayendo landmarks: $e');
    }

    return landmarks;
  }

  Map<String, double> _getKeypointCoords(dynamic keypoints, int index) {
    try {
      final point = keypoints[index];
      return {
        'x': (point['x'] as num).toDouble(),
        'y': (point['y'] as num).toDouble(),
        'z': (point['z'] as num?)?.toDouble() ?? 0.0,
      };
    } catch (e) {
      return {'x': 0.0, 'y': 0.0, 'z': 0.0};
    }
  }

  List<String> _detectFeatures(Map<String, double> metrics) {
    final features = <String>[];

    if (metrics['mouth_asymmetry']! > 0.15) {
      features.add('Asimetría bucal significativa');
    }
    if (metrics['eye_closure_deficit']! > 0.2) {
      features.add('Déficit en cierre ocular');
    }
    if (metrics['eyebrow_asymmetry']! > 0.12) {
      features.add('Asimetría en elevación de cejas');
    }
    if (metrics['nasolabial_fold']! > 0.1) {
      features.add('Asimetría en pliegue nasolabial');
    }

    return features;
  }

  bool _validateGenuineParalysis(double asymmetryScore, Map<String, double> metrics) {
    // Una parálisis genuina debe tener múltiples indicadores consistentes
    int indicators = 0;

    if (metrics['mouth_asymmetry']! > 0.1) indicators++;
    if (metrics['eye_closure_deficit']! > 0.15) indicators++;
    if (metrics['eyebrow_asymmetry']! > 0.1) indicators++;
    if (metrics['nasolabial_fold']! > 0.08) indicators++;

    // Se requieren al menos 2 indicadores para considerar parálisis genuina
    return indicators >= 2 && asymmetryScore > 0.15;
  }

  List<FacialAnalysisResult> getHistory() => List.unmodifiable(_history);

  void clearHistory() => _history.clear();

  Future<void> dispose() async {
    if (_faceMesh != null) {
      try {
        await _faceMesh.callMethod('dispose');
      } catch (e) {
        print('⚠️ Error disposing face mesh: $e');
      }
    }
    _initialized = false;
  }
}

