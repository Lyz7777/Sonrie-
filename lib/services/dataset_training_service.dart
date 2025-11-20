// lib/services/dataset_training_service.dart
import 'dart:math';
import 'dart:convert';
import '../models/facial_analysis_result.dart';
import 'facial_analyzer_web_service.dart';
import 'local_storage_service.dart';

/// Servicio para gestionar el entrenamiento del modelo con dataset (almacenamiento local)
class DatasetTrainingService {
  final _localStorage = LocalStorageService();
  final _analyzer = FacialAnalyzerWebService();

  /// Inicializar el servicio
  Future<void> init() async {
    await _localStorage.init();
  }

  /// Subir imagen al dataset con clasificación (almacenamiento local)
  Future<Map<String, dynamic>> uploadToDataset({
    required String imagePath,
    required List<int> imageBytes,
    required String classification, // 'normal', 'leve', 'moderada', 'severa', 'muy_severa'
    required int houseBrackmannGrade,
    String? affectedSide,
    String? notes,
    bool isTrainingSet = true,
  }) async {
    try {
      // 1. Convertir bytes a base64 para almacenar localmente
      final base64Image = base64Encode(imageBytes);
      final timestamp = DateTime.now().millisecondsSinceEpoch;
      final fileName = 'dataset_${timestamp}_${classification}.jpg';

      // 2. Crear data URL para analizar la imagen
      final dataUrl = 'data:image/jpeg;base64,$base64Image';

      // 3. Analizar la imagen para obtener métricas
      FacialAnalysisResult? analysis;
      try {
        analysis = await _analyzer.analyzeFaceFromUrl(dataUrl);
      } catch (e) {
        print('⚠️ Error analizando imagen: $e');
      }

      // 4. Guardar en almacenamiento local (IndexedDB)
      final imageData = {
        'file_name': fileName,
        'image_data': base64Image, // Imagen en base64
        'classification': classification,
        'house_brackmann_grade': houseBrackmannGrade,
        'affected_side': affectedSide ?? 'none',
        'metrics': analysis?.metrics,
        'calculated_score': analysis?.asymmetryScore,
        'notes': notes,
        'is_training_set': isTrainingSet,
        'verified': false,
        'is_active': true,
      };

      final id = await _localStorage.saveImage(imageData);

      print('✅ Imagen guardada localmente: $fileName (ID: $id)');

      return {
        'success': true,
        'id': id,
        'file_name': fileName,
        'message': 'Imagen añadida al dataset local correctamente',
      };
    } catch (e) {
      print('❌ Error guardando imagen localmente: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Calcular estadísticas del dataset (local)
  Future<Map<String, dynamic>> calculateDatasetStatistics() async {
    try {
      print('📊 Calculando estadísticas del dataset local...');

      // 1. Obtener todas las imágenes normales activas
      final normalImages = await _localStorage.getImagesByClassification('normal');

      if (normalImages.isEmpty) {
        throw Exception('No hay suficientes imágenes normales en el dataset');
      }

      print('📷 Imágenes normales encontradas: ${normalImages.length}');

      // 2. Extraer métricas
      final List<Map<String, double>> allMetrics = [];
      for (final img in normalImages) {
        if (img['metrics'] != null) {
          final metrics = Map<String, double>.from(
            (img['metrics'] as Map).map((k, v) => MapEntry(k.toString(), (v as num).toDouble())),
          );
          allMetrics.add(metrics);
        }
      }

      if (allMetrics.length < 10) {
        throw Exception('Se necesitan al menos 10 imágenes normales (tienes ${allMetrics.length})');
      }

      // 3. Calcular medias y desviaciones estándar
      final stats = _calculateMetricsStatistics(allMetrics);

      // 4. Contar imágenes por categoría
      final totalImages = await _localStorage.countImages();
      final normalCount = normalImages.length;
      final paralysisCount = totalImages - normalCount;

      // 5. Guardar nuevas estadísticas en almacenamiento local
      final newStats = {
        'version': DateTime.now().millisecondsSinceEpoch ~/ 1000,
        'total_images': totalImages,
        'normal_images': normalCount,
        'paralysis_images': paralysisCount,
        'mouth_asymmetry_mean': stats['mouth_asymmetry']!['mean'],
        'mouth_asymmetry_std': stats['mouth_asymmetry']!['std'],
        'eye_closure_mean': stats['eye_closure_deficit']!['mean'],
        'eye_closure_std': stats['eye_closure_deficit']!['std'],
        'eyebrow_asymmetry_mean': stats['eyebrow_asymmetry']!['mean'],
        'eyebrow_asymmetry_std': stats['eyebrow_asymmetry']!['std'],
        'nasolabial_fold_mean': stats['nasolabial_fold']!['mean'],
        'nasolabial_fold_std': stats['nasolabial_fold']!['std'],
        'lip_corner_symmetry_mean': stats['lip_corner_symmetry']!['mean'],
        'lip_corner_symmetry_std': stats['lip_corner_symmetry']!['std'],
        'eyebrow_elevation_mean': stats['eyebrow_elevation_diff']!['mean'],
        'eyebrow_elevation_std': stats['eyebrow_elevation_diff']!['std'],
        'notes': 'Calculado automáticamente con ${normalImages.length} imágenes normales',
      };

      await _localStorage.saveStatistics(newStats);

      print('✅ Estadísticas calculadas y guardadas localmente');

      return {
        'success': true,
        'statistics': newStats,
        'images_processed': normalImages.length,
        'message': 'Estadísticas calculadas correctamente con ${normalImages.length} imágenes',
      };
    } catch (e) {
      print('❌ Error calculando estadísticas: $e');
      return {
        'success': false,
        'error': e.toString(),
      };
    }
  }

  /// Calcular media y desviación estándar de las métricas
  Map<String, Map<String, double>> _calculateMetricsStatistics(
    List<Map<String, double>> allMetrics,
  ) {
    final metricKeys = [
      'mouth_asymmetry',
      'eye_closure_deficit',
      'eyebrow_asymmetry',
      'nasolabial_fold',
      'lip_corner_symmetry',
      'eyebrow_elevation_diff',
    ];

    final statistics = <String, Map<String, double>>{};

    for (final key in metricKeys) {
      // Extraer valores de esta métrica
      final values = allMetrics
          .where((m) => m.containsKey(key))
          .map((m) => m[key]!)
          .toList();

      if (values.isEmpty) {
        statistics[key] = {'mean': 0.0, 'std': 0.01};
        continue;
      }

      // Calcular media
      final mean = values.reduce((a, b) => a + b) / values.length;

      // Calcular desviación estándar
      final variance = values
          .map((v) => pow(v - mean, 2))
          .reduce((a, b) => a + b) / values.length;
      final std = sqrt(variance);

      statistics[key] = {
        'mean': mean,
        'std': std > 0 ? std : 0.01, // Evitar división por 0
      };

      print('  $key: mean=${mean.toStringAsFixed(4)}, std=${std.toStringAsFixed(4)}');
    }

    return statistics;
  }

  /// Obtener estadísticas activas del dataset (local)
  Future<Map<String, dynamic>?> getActiveStatistics() async {
    try {
      return await _localStorage.getActiveStatistics();
    } catch (e) {
      print('❌ Error obteniendo estadísticas: $e');
      return null;
    }
  }

  /// Obtener todas las imágenes del dataset (local)
  Future<List<Map<String, dynamic>>> getDatasetImages({
    String? classification,
    bool? verified,
    bool onlyActive = true,
  }) async {
    try {
      final images = await _localStorage.getAllImages(
        classification: classification,
        onlyActive: onlyActive,
      );

      // Filtrar por verificadas si se especifica
      if (verified != null) {
        return images.where((img) => img['verified'] == verified).toList();
      }

      return images;
    } catch (e) {
      print('❌ Error obteniendo imágenes: $e');
      return [];
    }
  }

  /// Verificar una imagen (marcarla como revisada)
  Future<bool> verifyImage(int imageId, {String? notes}) async {
    try {
      await _localStorage.updateImage(imageId, {
        'verified': true,
        'verified_at': DateTime.now().toIso8601String(),
        'notes': notes,
      });

      print('✅ Imagen verificada: $imageId');
      return true;
    } catch (e) {
      print('❌ Error verificando imagen: $e');
      return false;
    }
  }

  /// Desactivar una imagen de baja calidad
  Future<bool> deactivateImage(int imageId, String reason) async {
    try {
      await _localStorage.updateImage(imageId, {
        'is_active': false,
        'notes': 'Desactivada: $reason',
      });

      print('⚠️ Imagen desactivada: $imageId');
      return true;
    } catch (e) {
      print('❌ Error desactivando imagen: $e');
      return false;
    }
  }

  /// Obtener resumen del dataset (local)
  Future<Map<String, dynamic>> getDatasetSummary() async {
    try {
      final totalCount = await _localStorage.countImages();
      final normalCount = await _localStorage.countImages(classification: 'normal');

      final allImages = await _localStorage.getAllImages(onlyActive: true);
      final verifiedCount = allImages.where((img) => img['verified'] == true).length;

      final stats = await getActiveStatistics();

      return {
        'total_images': totalCount,
        'normal_images': normalCount,
        'paralysis_images': totalCount - normalCount,
        'verified_images': verifiedCount,
        'has_statistics': stats != null,
        'statistics_version': stats?['version'],
        'last_update': stats?['created_at'],
      };
    } catch (e) {
      print('❌ Error obteniendo resumen: $e');
      return {};
    }
  }

  /// Exportar dataset a archivo JSON (para backup)
  Future<String> exportDatasetToJson() async {
    try {
      return await _localStorage.exportDataset();
    } catch (e) {
      print('❌ Error exportando dataset: $e');
      rethrow;
    }
  }

  /// Importar dataset desde archivo JSON
  Future<void> importDatasetFromJson(String jsonData) async {
    try {
      await _localStorage.importDataset(jsonData);
    } catch (e) {
      print('❌ Error importando dataset: $e');
      rethrow;
    }
  }

  /// Obtener información de almacenamiento
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      return await _localStorage.getStorageInfo();
    } catch (e) {
      print('❌ Error obteniendo info de almacenamiento: $e');
      return {};
    }
  }

  /// Limpiar todo el dataset local
  Future<void> clearDataset() async {
    try {
      await _localStorage.clearDatabase();
      print('✅ Dataset local limpiado');
    } catch (e) {
      print('❌ Error limpiando dataset: $e');
      rethrow;
    }
  }
}

