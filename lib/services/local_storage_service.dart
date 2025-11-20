// lib/services/local_storage_service.dart
import 'dart:convert';
import 'dart:html' as html;

/// Servicio para almacenar el dataset localmente en IndexedDB
class LocalStorageService {
  static const String _dbName = 'sonrie_dataset_db';
  static const String _imagesStore = 'dataset_images';
  static const String _statsStore = 'dataset_statistics';
  static const int _dbVersion = 1;

  dynamic _db;

  /// Inicializar la base de datos local
  Future<void> init() async {
    try {
      _db = await html.window.indexedDB!.open(
        _dbName,
        version: _dbVersion,
        onUpgradeNeeded: (e) {
          final db = e.target.result;

          // Crear object store para imágenes
          if (!db.objectStoreNames!.contains(_imagesStore)) {
            final imageStore = db.createObjectStore(
              _imagesStore,
              keyPath: 'id',
              autoIncrement: true,
            );
            imageStore.createIndex('classification', 'classification', unique: false);
            imageStore.createIndex('created_at', 'created_at', unique: false);
          }

          // Crear object store para estadísticas
          if (!db.objectStoreNames!.contains(_statsStore)) {
            db.createObjectStore(_statsStore, keyPath: 'id', autoIncrement: true);
          }
        },
      );
      print('✅ Base de datos local inicializada');
    } catch (e) {
      print('❌ Error inicializando base de datos local: $e');
      rethrow;
    }
  }

  /// Guardar imagen en la base de datos local
  Future<int> saveImage(Map<String, dynamic> imageData) async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_imagesStore, 'readwrite');
      final store = txn.objectStore(_imagesStore);

      imageData['created_at'] = DateTime.now().toIso8601String();
      imageData['updated_at'] = DateTime.now().toIso8601String();

      final key = await store.add(imageData);
      await txn.completed;

      print('✅ Imagen guardada localmente con ID: $key');
      return key as int;
    } catch (e) {
      print('❌ Error guardando imagen: $e');
      rethrow;
    }
  }

  /// Obtener todas las imágenes
  Future<List<Map<String, dynamic>>> getAllImages({
    String? classification,
    bool onlyActive = true,
  }) async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_imagesStore, 'readonly');
      final store = txn.objectStore(_imagesStore);

      final List<Map<String, dynamic>> results = [];
      final cursorStream = store.openCursor(autoAdvance: true);

      await for (final cursor in cursorStream) {
        final value = cursor.value as Map;
        final data = Map<String, dynamic>.from(value);

        // Filtrar por clasificación si se especifica
        if (classification != null && data['classification'] != classification) {
          continue;
        }

        // Filtrar por activas si se especifica
        if (onlyActive && data['is_active'] == false) {
          continue;
        }

        results.add(data);
      }

      // Ordenar por fecha (más recientes primero)
      results.sort((a, b) {
        final dateA = DateTime.parse(a['created_at'] ?? '1970-01-01');
        final dateB = DateTime.parse(b['created_at'] ?? '1970-01-01');
        return dateB.compareTo(dateA);
      });

      return results;
    } catch (e) {
      print('❌ Error obteniendo imágenes: $e');
      return [];
    }
  }

  /// Obtener imágenes por clasificación
  Future<List<Map<String, dynamic>>> getImagesByClassification(
    String classification,
  ) async {
    return await getAllImages(classification: classification, onlyActive: true);
  }

  /// Contar imágenes
  Future<int> countImages({String? classification}) async {
    final images = await getAllImages(classification: classification);
    return images.length;
  }

  /// Guardar estadísticas
  Future<void> saveStatistics(Map<String, dynamic> stats) async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_statsStore, 'readwrite');
      final store = txn.objectStore(_statsStore);

      // Primero, desactivar todas las estadísticas anteriores
      final oldStats = await getActiveStatistics();
      if (oldStats != null) {
        oldStats['is_active'] = false;
        await store.put(oldStats);
      }

      // Guardar nuevas estadísticas
      stats['created_at'] = DateTime.now().toIso8601String();
      stats['is_active'] = true;

      await store.add(stats);
      await txn.completed;

      print('✅ Estadísticas guardadas localmente');
    } catch (e) {
      print('❌ Error guardando estadísticas: $e');
      rethrow;
    }
  }

  /// Obtener estadísticas activas
  Future<Map<String, dynamic>?> getActiveStatistics() async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_statsStore, 'readonly');
      final store = txn.objectStore(_statsStore);

      final cursorStream = store.openCursor(autoAdvance: true);

      await for (final cursor in cursorStream) {
        final value = cursor.value as Map;
        final data = Map<String, dynamic>.from(value);

        if (data['is_active'] == true) {
          return data;
        }
      }

      return null;
    } catch (e) {
      print('❌ Error obteniendo estadísticas: $e');
      return null;
    }
  }

  /// Actualizar una imagen
  Future<void> updateImage(int id, Map<String, dynamic> updates) async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_imagesStore, 'readwrite');
      final store = txn.objectStore(_imagesStore);

      // Obtener la imagen actual
      final current = await store.getObject(id);
      if (current == null) {
        throw Exception('Imagen no encontrada');
      }

      final currentData = Map<String, dynamic>.from(current as Map);
      currentData.addAll(updates);
      currentData['updated_at'] = DateTime.now().toIso8601String();

      await store.put(currentData);
      await txn.completed;

      print('✅ Imagen actualizada');
    } catch (e) {
      print('❌ Error actualizando imagen: $e');
      rethrow;
    }
  }

  /// Eliminar una imagen
  Future<void> deleteImage(int id) async {
    if (_db == null) await init();

    try {
      final txn = _db!.transaction(_imagesStore, 'readwrite');
      final store = txn.objectStore(_imagesStore);

      await store.delete(id);
      await txn.completed;

      print('✅ Imagen eliminada');
    } catch (e) {
      print('❌ Error eliminando imagen: $e');
      rethrow;
    }
  }

  /// Exportar dataset a JSON (para backup)
  Future<String> exportDataset() async {
    try {
      final images = await getAllImages(onlyActive: false);
      final stats = await getActiveStatistics();

      final export = {
        'version': 1,
        'exported_at': DateTime.now().toIso8601String(),
        'images': images,
        'statistics': stats,
        'total_images': images.length,
      };

      return jsonEncode(export);
    } catch (e) {
      print('❌ Error exportando dataset: $e');
      rethrow;
    }
  }

  /// Importar dataset desde JSON
  Future<void> importDataset(String jsonData) async {
    try {
      final data = jsonDecode(jsonData) as Map<String, dynamic>;
      final images = data['images'] as List;

      for (final image in images) {
        await saveImage(Map<String, dynamic>.from(image as Map));
      }

      if (data['statistics'] != null) {
        await saveStatistics(Map<String, dynamic>.from(data['statistics'] as Map));
      }

      print('✅ Dataset importado correctamente');
    } catch (e) {
      print('❌ Error importando dataset: $e');
      rethrow;
    }
  }

  /// Limpiar toda la base de datos
  Future<void> clearDatabase() async {
    if (_db == null) await init();

    try {
      final txnImages = _db!.transaction(_imagesStore, 'readwrite');
      final storeImages = txnImages.objectStore(_imagesStore);
      await storeImages.clear();
      await txnImages.completed;

      final txnStats = _db!.transaction(_statsStore, 'readwrite');
      final storeStats = txnStats.objectStore(_statsStore);
      await storeStats.clear();
      await txnStats.completed;

      print('✅ Base de datos limpiada');
    } catch (e) {
      print('❌ Error limpiando base de datos: $e');
      rethrow;
    }
  }

  /// Obtener tamaño aproximado del dataset
  Future<Map<String, dynamic>> getStorageInfo() async {
    try {
      final images = await getAllImages(onlyActive: false);

      int totalSize = 0;
      for (final image in images) {
        if (image['image_data'] != null) {
          final data = image['image_data'] as String;
          totalSize += data.length;
        }
      }

      final sizeMB = (totalSize / (1024 * 1024)).toStringAsFixed(2);

      return {
        'total_images': images.length,
        'total_bytes': totalSize,
        'total_mb': sizeMB,
        'normal_images': images.where((i) => i['classification'] == 'normal').length,
        'paralysis_images': images.where((i) => i['classification'] != 'normal').length,
      };
    } catch (e) {
      print('❌ Error obteniendo info de almacenamiento: $e');
      return {};
    }
  }
}

