import 'dart:async';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:math';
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

    // Intentar hasta 3 veces con diferentes configuraciones
    for (int attempt = 0; attempt < 3; attempt++) {
      try {
        // Guardar referencia temporal del elemento de imagen
        js.context['_tempAnalysisImg'] = imageElement;

        // Detectar rostros usando MediaPipe con configuración ajustada por intento
        final flipHorizontal = attempt == 1; // En el segundo intento, voltear la imagen
        final refineLandmarks = attempt != 2; // En el tercer intento, sin refinamiento
        final facesJsonPromise = js.context.callMethod('eval', ['''
          (async function() {
            try {
              const detector = window._faceMeshDetector;
              const image = window._tempAnalysisImg;
              
              if (!detector) {
                throw new Error('Detector no inicializado');
              }
              
              console.log('Intento de detección #${attempt + 1}');
              
              const faces = await detector.estimateFaces(image, {
                flipHorizontal: $flipHorizontal,
                staticImageMode: true
              });
              
              console.log('Rostros detectados:', faces ? faces.length : 0);
              
              if (!faces || faces.length === 0) {
                return null;
              }
              
              // Serializar a JSON simple para pasar a Dart
              const face = faces[0];
              
              // Validar que tenga keypoints
              if (!face.keypoints || face.keypoints.length < 400) {
                console.warn('Keypoints insuficientes:', face.keypoints?.length);
                return null;
              }
              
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

        // Si encontró un rostro, continuar con el análisis
        if (facesJson != null && facesJson != 'null') {
          // Limpiar referencia temporal
          js.context.callMethod('eval', ['delete window._tempAnalysisImg;']);

          return await _processDetectedFace(facesJson);
        }

        // Si es el último intento y no detectó nada, lanzar excepción
        if (attempt == 2) {
          js.context.callMethod('eval', ['delete window._tempAnalysisImg;']);
          throw Exception('No se detectó ningún rostro en la imagen después de 3 intentos. Asegúrate de que:\n- El rostro esté bien iluminado\n- El rostro ocupe al menos 30% de la imagen\n- No haya obstáculos (manos, cabello, gafas oscuras)');
        }

        // Esperar un poco antes del siguiente intento
        await Future.delayed(const Duration(milliseconds: 300));

      } catch (e) {
        if (attempt == 2) {
          print('Error analizando rostro después de 3 intentos: $e');
          js.context.callMethod('eval', ['delete window._tempAnalysisImg;']);
          rethrow;
        }
      }
    }

    throw Exception('No se pudo analizar el rostro');
  }

  /// Procesa un rostro detectado y retorna el resultado del análisis
  Future<FacialAnalysisResult> _processDetectedFace(String facesJson) async {
    try {

      // Parsear JSON
      final faceData = js.context['JSON'].callMethod('parse', [facesJson]);

      // Convertir keypoints a mapa de landmarks
      final landmarks = _extractLandmarksFromKeypointsJson(faceData);

      // Validar que tenemos landmarks suficientes
      if (landmarks.isEmpty ||
          !landmarks.containsKey('leftMouth') ||
          !landmarks.containsKey('rightMouth') ||
          !landmarks.containsKey('leftEye') ||
          !landmarks.containsKey('rightEye')) {
        throw Exception('Landmarks insuficientes para análisis. Por favor, intenta con otra imagen.');
      }

      // Calcular métricas individuales MEJORADAS
      final metrics = <String, double>{
        'mouth_asymmetry': FacialMetrics.calculateMouthAsymmetry(landmarks),
        'eye_closure_deficit': FacialMetrics.calculateEyeClosureDeficit(landmarks),
        'eyebrow_asymmetry': FacialMetrics.calculateEyebrowAsymmetry(landmarks),
        'nasolabial_fold': FacialMetrics.calculateNasolabialFoldAsymmetry(landmarks),
        // Métricas adicionales para mejor análisis
        'ear_left': FacialMetrics.calculateEAR(landmarks, true),
        'ear_right': FacialMetrics.calculateEAR(landmarks, false),
        'mar': FacialMetrics.calculateMAR(landmarks),
        'lip_corner_symmetry': FacialMetrics.calculateLipCornerSymmetry(landmarks),
        'eyebrow_elevation_diff': FacialMetrics.calculateEyebrowElevationDiff(landmarks),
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
      print('Error procesando rostro detectado: $e');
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

    // Valores de referencia estadísticos (rostros normales)
    const normalValues = {
      'mouth_asymmetry': 0.08,
      'eye_closure_deficit': 0.06,
      'eyebrow_asymmetry': 0.07,
      'nasolabial_fold': 0.09,
      'lip_corner_symmetry': 0.08,
      'eyebrow_elevation_diff': 0.06,
    };

    const stdDevValues = {
      'mouth_asymmetry': 0.04,
      'eye_closure_deficit': 0.03,
      'eyebrow_asymmetry': 0.035,
      'nasolabial_fold': 0.045,
      'lip_corner_symmetry': 0.04,
      'eyebrow_elevation_diff': 0.03,
    };

    // Función auxiliar para calcular Z-score
    double calculateZScore(String key) {
      final value = metrics[key] ?? 0.0;
      final normal = normalValues[key] ?? 0.0;
      final stdDev = stdDevValues[key] ?? 0.01;
      return (value - normal) / stdDev;
    }

    // Análisis de ojos usando Z-scores
    final eyeZScore = calculateZScore('eye_closure_deficit');
    if (eyeZScore > 4.0) {
      features.add('🔴 Lagoftalmos severo - cierre ocular muy comprometido');
    } else if (eyeZScore > 2.5) {
      features.add('🟡 Lagoftalmos moderado - cierre incompleto de párpado');
    } else if (eyeZScore > 1.5) {
      features.add('🟢 Cierre ocular levemente asimétrico');
    }

    // Análisis de boca usando Z-scores
    final mouthZScore = calculateZScore('mouth_asymmetry');
    final lipZScore = calculateZScore('lip_corner_symmetry');
    final maxMouthZScore = max(mouthZScore, lipZScore);

    if (maxMouthZScore > 4.0) {
      features.add('🔴 Asimetría labial grave - comisura muy caída');
    } else if (maxMouthZScore > 2.5) {
      features.add('🟡 Asimetría labial moderada-severa');
    } else if (maxMouthZScore > 1.5) {
      features.add('🟢 Asimetría labial leve a moderada');
    }

    // Análisis de cejas usando Z-scores
    final browZScore = calculateZScore('eyebrow_asymmetry');
    final browElevZScore = calculateZScore('eyebrow_elevation_diff');
    final maxBrowZScore = max(browZScore, browElevZScore);

    if (maxBrowZScore > 4.0) {
      features.add('🔴 Parálisis frontal severa - sin movimiento de frente');
    } else if (maxBrowZScore > 2.5) {
      features.add('🟡 Elevación de cejas muy asimétrica');
    } else if (maxBrowZScore > 1.5) {
      features.add('🟢 Movimiento frontal levemente limitado');
    }

    // Análisis del pliegue nasolabial usando Z-scores
    final nasolabialZScore = calculateZScore('nasolabial_fold');
    if (nasolabialZScore > 4.0) {
      features.add('🔴 Pliegue nasolabial muy asimétrico - signo de parálisis severa');
    } else if (nasolabialZScore > 2.5) {
      features.add('🟡 Pliegue nasolabial moderadamente asimétrico');
    } else if (nasolabialZScore > 1.5) {
      features.add('🟢 Pliegue nasolabial levemente asimétrico');
    }

    // Si no hay características anormales detectadas
    if (features.isEmpty) {
      features.add('✅ Simetría facial dentro de parámetros normales');
    }

    return features;
  }

  bool _validateGenuineParalysis(double asymmetryScore, Map<String, double> metrics) {
    // VALIDACIÓN USANDO ANÁLISIS ESTADÍSTICO
    // Compara cada métrica contra valores normales usando desviaciones estándar

    // Valores de referencia normales (del estudio estadístico)
    const normalValues = {
      'mouth_asymmetry': 0.08,
      'eye_closure_deficit': 0.06,
      'eyebrow_asymmetry': 0.07,
      'nasolabial_fold': 0.09,
      'lip_corner_symmetry': 0.08,
      'eyebrow_elevation_diff': 0.06,
    };

    const stdDevValues = {
      'mouth_asymmetry': 0.04,
      'eye_closure_deficit': 0.03,
      'eyebrow_asymmetry': 0.035,
      'nasolabial_fold': 0.045,
      'lip_corner_symmetry': 0.04,
      'eyebrow_elevation_diff': 0.03,
    };

    // Contar cuántas métricas están significativamente por encima de lo normal
    int metricsAbove2SD = 0;  // Más de 2 desviaciones estándar (anormal)
    int metricsAbove3SD = 0;  // Más de 3 desviaciones estándar (muy anormal)

    for (final key in normalValues.keys) {
      if (metrics.containsKey(key)) {
        final value = metrics[key] ?? 0.0;
        final normal = normalValues[key]!;
        final stdDev = stdDevValues[key]!;

        // Calcular cuántas desviaciones estándar por encima de la media
        final zScore = (value - normal) / stdDev;

        if (zScore > 2.0) metricsAbove2SD++;
        if (zScore > 3.0) metricsAbove3SD++;
      }
    }

    // Criterio 1: Score global muy alto (más de 3 desviaciones estándar)
    if (asymmetryScore > 0.60) return true;

    // Criterio 2: Al menos 2 métricas muy anormales (>3 SD)
    if (metricsAbove3SD >= 2) return true;

    // Criterio 3: Muchas métricas moderadamente anormales (>2 SD)
    if (metricsAbove2SD >= 4) return true;

    // Criterio 4: Combinación de score moderado y métricas anormales
    if (asymmetryScore > 0.35 && metricsAbove2SD >= 3) return true;

    // Criterio 5: Al menos una métrica muy anormal Y score moderado
    if (metricsAbove3SD >= 1 && asymmetryScore > 0.40) return true;

    // Por defecto: No es parálisis genuina
    // Rostros normales tendrán métricas dentro de 2 desviaciones estándar
    return false;
  }

  /// Analiza múltiples imágenes y las compara
  Future<Map<String, dynamic>> analyzeMultipleImages(List<html.ImageElement> images) async {
    if (images.isEmpty) {
      throw Exception('No se proporcionaron imágenes para analizar');
    }

    final results = <FacialAnalysisResult>[];
    final errors = <String>[];

    // Analizar cada imagen
    for (int i = 0; i < images.length; i++) {
      try {
        final result = await analyzeFaceFromImageElement(images[i]);
        results.add(result.copyWith(label: 'Imagen ${i + 1}'));
      } catch (e) {
        errors.add('Imagen ${i + 1}: $e');
      }
    }

    if (results.isEmpty) {
      throw Exception('No se pudo analizar ninguna imagen: ${errors.join(", ")}');
    }

    // Ordenar por severidad (score de asimetría descendente)
    results.sort((a, b) => b.asymmetryScore.compareTo(a.asymmetryScore));

    // Encontrar la imagen con mayor severidad
    final mostSevere = results.first;
    final leastSevere = results.last;

    // Calcular promedios
    final avgAsymmetry = results.map((r) => r.asymmetryScore).reduce((a, b) => a + b) / results.length;
    final avgConfidence = results.map((r) => r.confidence).reduce((a, b) => a + b) / results.length;

    // Análisis comparativo
    final comparison = <String>[];

    if (results.length > 1) {
      final range = mostSevere.asymmetryScore - leastSevere.asymmetryScore;

      if (range > 0.3) {
        comparison.add('⚠️ Variabilidad alta entre imágenes (${(range * 100).toStringAsFixed(1)}%)');
        comparison.add('Esto podría indicar diferentes expresiones o ángulos faciales');
      } else if (range > 0.15) {
        comparison.add('📊 Variabilidad moderada entre imágenes');
      } else {
        comparison.add('✅ Resultados consistentes entre todas las imágenes');
      }

      // Identificar patrones
      final gradeDistribution = <HouseBrackmannGrade, int>{};
      for (var result in results) {
        gradeDistribution[result.grade] = (gradeDistribution[result.grade] ?? 0) + 1;
      }

      if (gradeDistribution.length == 1) {
        comparison.add('✅ Todas las imágenes muestran el mismo grado: ${mostSevere.grade.description}');
      } else {
        comparison.add('📈 Grados detectados: ${gradeDistribution.entries.map((e) => '${e.key.shortDescription} (${e.value}x)').join(", ")}');
      }

      // Recomendación
      if (mostSevere.grade.index >= 4) {
        comparison.add('🔴 CRÍTICO: Se detectó parálisis severa en al menos una imagen');
      } else if (mostSevere.grade.index >= 3) {
        comparison.add('🟡 MODERADO: Se detectó parálisis moderada-severa');
      }
    }

    return {
      'results': results,
      'mostSevere': mostSevere,
      'leastSevere': leastSevere,
      'averageAsymmetry': avgAsymmetry,
      'averageConfidence': avgConfidence,
      'comparison': comparison,
      'errors': errors,
      'totalAnalyzed': results.length,
      'totalProvided': images.length,
    };
  }

  /// Analiza múltiples imágenes desde URLs
  Future<Map<String, dynamic>> analyzeMultipleImagesFromUrls(List<String> imageUrls) async {
    final images = <html.ImageElement>[];
    final completer = Completer<List<html.ImageElement>>();
    int loadedCount = 0;
    int errorCount = 0;

    for (final url in imageUrls) {
      final img = html.ImageElement()
        ..crossOrigin = 'anonymous'
        ..src = url;

      img.onLoad.listen((_) {
        images.add(img);
        loadedCount++;
        if (loadedCount + errorCount == imageUrls.length) {
          completer.complete(images);
        }
      });

      img.onError.listen((e) {
        errorCount++;
        print('⚠️ Error cargando imagen: $url');
        if (loadedCount + errorCount == imageUrls.length) {
          completer.complete(images);
        }
      });
    }

    final loadedImages = await completer.future;
    return await analyzeMultipleImages(loadedImages);
  }

  /// Compara un análisis con el historial para detectar progresión
  Map<String, dynamic> compareWithHistory(FacialAnalysisResult current) {
    if (_history.isEmpty) {
      return {
        'hasHistory': false,
        'message': 'No hay análisis previos para comparar',
      };
    }

    final previous = _history.last;
    final asymmetryChange = current.asymmetryScore - previous.asymmetryScore;
    final gradeChange = current.grade.index - previous.grade.index;

    final comparison = <String>[];

    if (gradeChange > 0) {
      comparison.add('⬆️ Deterioro detectado: ${previous.grade.shortDescription} → ${current.grade.shortDescription}');
    } else if (gradeChange < 0) {
      comparison.add('⬇️ Mejoría detectada: ${previous.grade.shortDescription} → ${current.grade.shortDescription}');
    } else {
      comparison.add('➡️ Sin cambio en el grado: ${current.grade.shortDescription}');
    }

    if (asymmetryChange.abs() > 0.1) {
      final direction = asymmetryChange > 0 ? 'aumentó' : 'disminuyó';
      comparison.add('Score de asimetría $direction en ${(asymmetryChange.abs() * 100).toStringAsFixed(1)}%');
    }

    return {
      'hasHistory': true,
      'previous': previous,
      'current': current,
      'asymmetryChange': asymmetryChange,
      'gradeChange': gradeChange,
      'comparison': comparison,
      'trend': gradeChange > 0 ? 'deteriorating' : (gradeChange < 0 ? 'improving' : 'stable'),
    };
  }

  /// Detecta automáticamente el tipo de expresión facial en la imagen
  String detectExpressionType(Map<String, dynamic> landmarks, Map<String, double> metrics) {
    try {
      // Analizar MAR (Mouth Aspect Ratio) para detectar boca abierta
      final mar = metrics['mar'] ?? 0.0;
      if (mar > 0.4) {
        return 'mouthOpen';
      }

      // Analizar EAR (Eye Aspect Ratio) para detectar ojos cerrados
      final earLeft = metrics['ear_left'] ?? 0.3;
      final earRight = metrics['ear_right'] ?? 0.3;
      final avgEAR = (earLeft + earRight) / 2;

      if (avgEAR < 0.15) {
        return 'eyesClosed';
      }

      // Analizar elevación de cejas
      final browElevation = metrics['eyebrow_elevation_diff'] ?? 0.0;
      if (browElevation > 0.20) {
        return 'eyebrowsRaised';
      }

      // Analizar sonrisa (comisuras elevadas + MAR moderado)
      final lipCornerSymmetry = metrics['lip_corner_symmetry'] ?? 0.0;
      if (mar > 0.15 && mar < 0.35 && lipCornerSymmetry > 0.08) {
        return 'smile';
      }

      // Por defecto: reposo
      return 'rest';
    } catch (e) {
      print('⚠️ Error detectando expresión: $e');
      return 'rest';
    }
  }

  /// Valida si una imagen tiene la expresión esperada
  bool validateExpectedExpression(
    Map<String, dynamic> landmarks,
    Map<String, double> metrics,
    String expectedExpression,
  ) {
    final detectedExpression = detectExpressionType(landmarks, metrics);

    // Permitir algunas variaciones
    if (expectedExpression == 'rest' &&
        (detectedExpression == 'rest' || detectedExpression == 'noseScrunch')) {
      return true;
    }

    return detectedExpression == expectedExpression;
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

