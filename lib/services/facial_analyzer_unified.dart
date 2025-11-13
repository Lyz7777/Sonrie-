import 'package:flutter/foundation.dart' show kIsWeb;
import '../models/facial_analysis_result.dart';

// Importación condicional según plataforma
import 'facial_analyzer_service.dart' if (dart.library.html) 'facial_analyzer_web_service.dart';

/// Servicio unificado que detecta la plataforma y usa el analizador correcto
class FacialAnalyzerUnified {
  static final FacialAnalyzerUnified _instance = FacialAnalyzerUnified._();
  FacialAnalyzerUnified._();
  factory FacialAnalyzerUnified() => _instance;

  dynamic _service;
  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    if (kIsWeb) {
      // Usar servicio web con TensorFlow.js y MediaPipe
      final webService = await _loadWebService();
      await webService.init();
      _service = webService;
    } else {
      // Usar servicio móvil con Google ML Kit
      final mobileService = await _loadMobileService();
      await mobileService.init();
      _service = mobileService;
    }

    _initialized = true;
  }

  Future<dynamic> _loadWebService() async {
    // Importar dinámicamente el servicio web
    final module = await import('facial_analyzer_web_service.dart');
    return module.FacialAnalyzerWebService();
  }

  Future<dynamic> _loadMobileService() async {
    // Importar dinámicamente el servicio móvil
    final module = await import('facial_analyzer_service.dart');
    return module.FacialAnalyzerService();
  }

  /// Analiza desde URL (principalmente para web)
  Future<FacialAnalysisResult> analyzeFaceFromUrl(String imageUrl) async {
    if (!_initialized) await init();

    if (kIsWeb) {
      return await _service.analyzeFaceFromUrl(imageUrl);
    } else {
      throw UnsupportedError('analyzeFaceFromUrl solo está disponible en web');
    }
  }

  /// Analiza desde archivo (principalmente para móvil)
  Future<FacialAnalysisResult> analyzeFaceFromFile(dynamic inputImage) async {
    if (!_initialized) await init();

    if (!kIsWeb) {
      return await _service.analyzeFace(inputImage);
    } else {
      throw UnsupportedError('analyzeFaceFromFile solo está disponible en móvil');
    }
  }

  bool get isWeb => kIsWeb;

  bool get isInitialized => _initialized;

  Future<void> dispose() async {
    if (_service != null) {
      await _service.dispose();
    }
    _initialized = false;
  }
}

// Función helper para facilitar el uso
Future<dynamic> import(String uri) async {
  // Esta es una función placeholder
  // En realidad, Dart no soporta importación dinámica de esta manera
  // pero el código de arriba muestra la idea conceptual
  throw UnimplementedError('Use importación condicional en su lugar');
}

