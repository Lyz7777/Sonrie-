import 'dart:async';
import 'dart:convert';
import 'dart:html' as html;
import 'dart:js' as js;
import 'dart:typed_data';

/// Servicio para gestionar datasets de imágenes de parálisis facial
/// Descarga imágenes reales de repositorios públicos y las guarda localmente
class DatasetManagerService {
  static final DatasetManagerService _instance = DatasetManagerService._();
  DatasetManagerService._();
  factory DatasetManagerService() => _instance;

  // Repositorios públicos de datasets médicos de parálisis facial
  static const _datasetSources = {
    'facial_palsy_database': {
      'name': 'Facial Palsy Database (University of Nottingham)',
      'description': 'Dataset médico de imágenes de parálisis facial',
      'url': 'https://www.nottingham.ac.uk/research/groups/cvl/datasets/facial-palsy.aspx',
      'type': 'medical',
    },
    'youtube_faces': {
      'name': 'YouTube Faces with Facial Palsy',
      'description': 'Videos de YouTube de personas con parálisis facial',
      'type': 'video',
    },
    'house_brackmann_samples': {
      'name': 'House-Brackmann Grade Samples',
      'description': 'Imágenes de ejemplo para cada grado de House-Brackmann',
      'type': 'graded',
    },
  };

  /// URLs de ejemplo de imágenes médicas de parálisis facial (dominio público)
  /// IMPORTANTE: Estas son URLs de ejemplo. Debes obtener permisos adecuados
  /// para uso médico real y cumplir con HIPAA/GDPR
  static const _sampleImages = [
    // Estas URLs son placeholders - debes reemplazarlas con fuentes legítimas
    'https://upload.wikimedia.org/wikipedia/commons/thumb/8/8e/Peripheral_seventh_nerve_palsy.jpg/220px-Peripheral_seventh_nerve_palsy.jpg',
  ];

  /// Descarga una imagen y la guarda en el ordenador del usuario
  Future<void> downloadImageToLocal(String imageUrl, String filename) async {
    try {
      // Hacer fetch de la imagen
      final response = await html.window.fetch(imageUrl);

      if (response.status != 200) {
        throw Exception('Error al descargar imagen: ${response.statusText}');
      }

      // Obtener los bytes de la imagen
      final blob = await response.blob();

      // Crear URL del blob
      final blobUrl = html.Url.createObjectUrlFromBlob(blob);

      // Crear enlace de descarga
      final anchor = html.AnchorElement(href: blobUrl)
        ..setAttribute('download', filename)
        ..style.display = 'none';

      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();

      // Liberar el blob URL
      html.Url.revokeObjectUrl(blobUrl);

      print('✅ Imagen descargada: $filename');
    } catch (e) {
      print('❌ Error descargando imagen: $e');
      rethrow;
    }
  }

  /// Descarga múltiples imágenes de un dataset
  Future<void> downloadDataset({
    required String datasetName,
    required List<String> imageUrls,
    String folderPrefix = 'facial_palsy_dataset',
  }) async {
    print('📥 Iniciando descarga de dataset: $datasetName');
    print('📊 Total de imágenes: ${imageUrls.length}');

    int downloaded = 0;
    int failed = 0;

    for (int i = 0; i < imageUrls.length; i++) {
      try {
        final filename = '${folderPrefix}_${datasetName}_image_${i + 1}.jpg';
        await downloadImageToLocal(imageUrls[i], filename);
        downloaded++;

        // Pequeña pausa entre descargas para no saturar
        await Future.delayed(const Duration(milliseconds: 500));
      } catch (e) {
        print('⚠️ Error en imagen ${i + 1}: $e');
        failed++;
      }
    }

    print('✅ Descarga completada: $downloaded exitosas, $failed fallidas');
  }

  /// Permite al usuario seleccionar múltiples imágenes de su ordenador
  Future<List<Map<String, dynamic>>> selectImagesFromComputer() async {
    final completer = Completer<List<Map<String, dynamic>>>();

    final input = html.FileUploadInputElement()
      ..accept = 'image/*'
      ..multiple = true;

    input.onChange.listen((e) async {
      final files = input.files;
      if (files == null || files.isEmpty) {
        completer.complete([]);
        return;
      }

      final imageList = <Map<String, dynamic>>[];

      for (final file in files) {
        final reader = html.FileReader();

        final readerCompleter = Completer<void>();

        reader.onLoadEnd.listen((_) {
          imageList.add({
            'name': file.name,
            'size': file.size,
            'type': file.type,
            'data': reader.result, // Base64 data URL
            'lastModified': DateTime.fromMillisecondsSinceEpoch(file.lastModified ?? 0),
          });
          readerCompleter.complete();
        });

        reader.readAsDataUrl(file);
        await readerCompleter.future;
      }

      completer.complete(imageList);
    });

    input.click();

    return completer.future;
  }

  /// Procesa imágenes en escala de grises usando Canvas
  Future<String> convertToGrayscale(String imageDataUrl) async {
    final completer = Completer<String>();

    final img = html.ImageElement()
      ..src = imageDataUrl;

    img.onLoad.listen((_) {
      // Crear canvas
      final canvas = html.CanvasElement(
        width: img.naturalWidth,
        height: img.naturalHeight,
      );

      final ctx = canvas.context2D;

      // Dibujar imagen original
      ctx.drawImage(img, 0, 0);

      // Obtener datos de píxeles
      final imageData = ctx.getImageData(0, 0, canvas.width!, canvas.height!);
      final data = imageData.data;

      // Convertir a escala de grises
      for (int i = 0; i < data.length; i += 4) {
        final gray = (data[i] * 0.299 + data[i + 1] * 0.587 + data[i + 2] * 0.114).round();
        data[i] = gray;     // R
        data[i + 1] = gray; // G
        data[i + 2] = gray; // B
        // data[i + 3] es alpha, no se modifica
      }

      // Volver a poner los datos procesados
      ctx.putImageData(imageData, 0, 0);

      // Convertir a data URL
      final grayscaleDataUrl = canvas.toDataUrl('image/jpeg', 0.9);
      completer.complete(grayscaleDataUrl);
    });

    img.onError.listen((e) {
      completer.completeError('Error procesando imagen');
    });

    return completer.future;
  }

  /// Descarga una imagen procesada en escala de grises
  Future<void> downloadGrayscaleImage(String imageDataUrl, String filename) async {
    try {
      final grayscaleUrl = await convertToGrayscale(imageDataUrl);

      // Crear enlace de descarga
      final anchor = html.AnchorElement(href: grayscaleUrl)
        ..setAttribute('download', 'grayscale_$filename')
        ..style.display = 'none';

      html.document.body?.append(anchor);
      anchor.click();
      anchor.remove();

      print('✅ Imagen en escala de grises descargada: grayscale_$filename');
    } catch (e) {
      print('❌ Error procesando imagen en escala de grises: $e');
      rethrow;
    }
  }

  /// Extrae características usando OpenCV.js (requiere opencv.js cargado)
  Future<Map<String, dynamic>> extractFeaturesWithOpenCV(String imageDataUrl) async {
    final completer = Completer<Map<String, dynamic>>();

    // Verificar si OpenCV.js está disponible
    if (js.context['cv'] == null) {
      throw Exception('OpenCV.js no está cargado. Incluye <script src="https://docs.opencv.org/4.x/opencv.js"></script>');
    }

    final img = html.ImageElement()
      ..src = imageDataUrl;

    img.onLoad.listen((_) {
      try {
        // Guardar referencia del img en una variable global temporal
        js.context['_tempImg'] = img;

        // Ejecutar código OpenCV.js usando js.context y devolver JSON serializado
        final resultJson = js.context.callMethod('eval', ['''
          (function() {
            try {
              // Obtener imagen desde la variable temporal
              const img = window._tempImg;
              const src = cv.imread(img);
              
              // Convertir a escala de grises
              const gray = new cv.Mat();
              cv.cvtColor(src, gray, cv.COLOR_RGBA2GRAY, 0);
              
              // Detectar bordes usando Canny
              const edges = new cv.Mat();
              cv.Canny(gray, edges, 50, 150, 3, false);
              
              // Detectar contornos
              const contours = new cv.MatVector();
              const hierarchy = new cv.Mat();
              cv.findContours(edges, contours, hierarchy, cv.RETR_EXTERNAL, cv.CHAIN_APPROX_SIMPLE);
              
              // Calcular características
              const numContours = contours.size();
              let totalArea = 0;
              let maxArea = 0;
              let moments = null;
              
              if (numContours > 0) {
                for (let i = 0; i < numContours; i++) {
                  const contour = contours.get(i);
                  const area = cv.contourArea(contour);
                  totalArea += area;
                  if (area > maxArea) maxArea = area;
                }
                
                // Calcular momentos para análisis de forma del primer contorno
                moments = cv.moments(contours.get(0), false);
              }
              
              // Liberar memoria
              src.delete();
              gray.delete();
              edges.delete();
              contours.delete();
              hierarchy.delete();
              
              // Limpiar referencia temporal
              delete window._tempImg;
              
              // Serializar a JSON
              return JSON.stringify({
                width: img.naturalWidth || img.width,
                height: img.naturalHeight || img.height,
                numContours: numContours,
                totalArea: totalArea,
                maxArea: maxArea,
                moments: moments ? {
                  m00: moments.m00,
                  m10: moments.m10,
                  m01: moments.m01,
                  m20: moments.m20,
                  m11: moments.m11,
                  m02: moments.m02
                } : null,
                success: true
              });
            } catch (e) {
              // Limpiar referencia temporal en caso de error
              if (window._tempImg) delete window._tempImg;
              
              return JSON.stringify({
                success: false,
                error: e.toString()
              });
            }
          })()
        ''']);

        // Parsear JSON usando JavaScript
        final result = js.context['JSON'].callMethod('parse', [resultJson]);
        final jsResult = result as js.JsObject;

        // Acceder a las propiedades correctamente
        final success = jsResult['success'] as bool;

        if (success) {
          final momentsObj = jsResult['moments'];
          Map<String, dynamic>? momentsMap;

          if (momentsObj != null) {
            final momentsCast = momentsObj as js.JsObject;
            momentsMap = {
              'm00': momentsCast['m00'],
              'm10': momentsCast['m10'],
              'm01': momentsCast['m01'],
              'm20': momentsCast['m20'],
              'm11': momentsCast['m11'],
              'm02': momentsCast['m02'],
            };
          }

          completer.complete({
            'width': jsResult['width'],
            'height': jsResult['height'],
            'numContours': jsResult['numContours'],
            'totalArea': jsResult['totalArea'],
            'maxArea': jsResult['maxArea'],
            'moments': momentsMap,
          });
        } else {
          completer.completeError('Error en OpenCV: ${jsResult['error']}');
        }
      } catch (e) {
        // Limpiar referencia temporal en caso de error
        js.context['_tempImg'] = null;
        completer.completeError('Error en procesamiento OpenCV: $e');
      }
    });

    return completer.future;
  }

  /// Guía para obtener datasets legítimos
  Map<String, dynamic> getDatasetGuide() {
    return {
      'medical_databases': [
        {
          'name': 'Kaggle Medical Datasets',
          'url': 'https://www.kaggle.com/datasets',
          'search': 'facial palsy OR bell\'s palsy OR facial paralysis',
          'license': 'Varía por dataset',
        },
        {
          'name': 'NIH National Library of Medicine',
          'url': 'https://medpix.nlm.nih.gov/',
          'search': 'Facial nerve palsy',
          'license': 'Dominio público (uso educativo)',
        },
        {
          'name': 'OpenNeuro',
          'url': 'https://openneuro.org/',
          'search': 'Facial movement disorders',
          'license': 'Dominio público',
        },
        {
          'name': 'PhysioNet',
          'url': 'https://physionet.org/',
          'search': 'Facial analysis datasets',
          'license': 'Varía por dataset',
        },
      ],
      'video_sources': [
        {
          'name': 'YouTube Medical Education Channels',
          'description': 'Videos educativos de neurología con ejemplos de parálisis facial',
          'note': 'Requiere permiso para uso con fines de entrenamiento',
        },
      ],
      'recommendations': [
        '1. Siempre verifica las licencias y permisos de uso',
        '2. Para uso médico, asegúrate de cumplir con HIPAA (EE.UU.) o GDPR (UE)',
        '3. Anonimiza todas las imágenes (elimina metadatos, desenfoca rostros si es necesario)',
        '4. Documenta la fuente de cada imagen en tu dataset',
        '5. Considera balancear el dataset con casos de diferentes grados de severidad',
        '6. Incluye casos de control (rostros sin parálisis) para reducir falsos positivos',
      ],
      'house_brackmann_grades': {
        'I': 'Normal - Sin asimetría',
        'II': 'Disfunción leve - Asimetría apenas perceptible',
        'III': 'Disfunción moderada - Asimetría obvia pero no desfigurante',
        'IV': 'Disfunción moderadamente severa - Debilidad obvia y/o asimetría desfigurante',
        'V': 'Disfunción severa - Apenas movimiento perceptible',
        'VI': 'Parálisis total - Sin movimiento',
      },
    };
  }

  /// Muestra la guía de datasets en consola
  void printDatasetGuide() {
    final guide = getDatasetGuide();
    print('═══════════════════════════════════════════════════════════');
    print('📚 GUÍA PARA OBTENER DATASETS DE PARÁLISIS FACIAL');
    print('═══════════════════════════════════════════════════════════');
    print('\n🏥 BASES DE DATOS MÉDICAS:');
    for (final db in guide['medical_databases']) {
      print('\n  • ${db['name']}');
      print('    URL: ${db['url']}');
      print('    Búsqueda: ${db['search']}');
      print('    Licencia: ${db['license']}');
    }
    print('\n\n📹 FUENTES DE VIDEO:');
    for (final source in guide['video_sources']) {
      print('\n  • ${source['name']}');
      print('    ${source['description']}');
      print('    Nota: ${source['note']}');
    }
    print('\n\n RECOMENDACIONES:');
    for (final rec in guide['recommendations']) {
      print('  $rec');
    }
    print('\n═══════════════════════════════════════════════════════════\n');
  }
}

