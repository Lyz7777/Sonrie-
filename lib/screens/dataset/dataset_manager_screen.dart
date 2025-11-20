import 'package:flutter/material.dart';
import '../../services/dataset_manager_service.dart';
import '../services/app_header.dart';

/// Pantalla para gestionar datasets de entrenamiento de parálisis facial
class DatasetManagerScreen extends StatefulWidget {
  const DatasetManagerScreen({super.key});

  @override
  State<DatasetManagerScreen> createState() => _DatasetManagerScreenState();
}

class _DatasetManagerScreenState extends State<DatasetManagerScreen> {
  final _datasetManager = DatasetManagerService();
  bool _isProcessing = false;
  String _statusMessage = '';
  int _imagesProcessed = 0;

  @override
  void initState() {
    super.initState();
    // Mostrar guía en consola
    _datasetManager.printDatasetGuide();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(
        title: 'Gestor de Dataset',
        showBackButton: true,
        gradientColors: [
          Color(0xFFB8A8D9), // Morado claro
          Color(0xFF9B8BC4), // Morado medio
        ],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [
              Color(0xFFD4C5E8),
              Color(0xFFE8DDF5),
              Color(0xFFF5F0FF),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  Container(
                    width: 80,
                    height: 80,
                    decoration: BoxDecoration(
                      color: Colors.white.withValues(alpha: 0.9),
                      shape: BoxShape.circle,
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFB8A8D9).withValues(alpha: 0.3),
                          blurRadius: 20,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.dataset_outlined,
                      color: Color(0xFFB8A8D9),
                      size: 35,
                    ),
                  ),
                  const SizedBox(height: 16),
                  const Text(
                    'Gestor de Dataset',
                    style: TextStyle(
                      fontSize: 28,
                      fontWeight: FontWeight.w700,
                      color: Color(0xFF7B68A8),
                      letterSpacing: 0.5,
                    ),
                  ),
                  const SizedBox(height: 6),
                  Text(
                    'Recopila imágenes reales para entrenamiento',
                    style: TextStyle(
                      fontSize: 15,
                      color: const Color(0xFF7B68A8).withValues(alpha: 0.7),
                      fontWeight: FontWeight.w400,
                    ),
                  ),
                ],
              ),
            ),

            // Content
            Expanded(
                child: ListView(
                  padding: const EdgeInsets.all(24),
                  children: [
                    // Status Card
                    if (_isProcessing || _statusMessage.isNotEmpty)
                      _buildStatusCard(),

                    const SizedBox(height: 20),

                    // Información sobre datasets
                    _buildInfoCard(
                      title: '📚 Fuentes Recomendadas',
                      items: [
                        'Kaggle Medical Datasets',
                        'NIH National Library of Medicine (MedPix)',
                        'OpenNeuro',
                        'PhysioNet',
                        'YouTube Medical Education Channels',
                      ],
                    ),

                    const SizedBox(height: 20),

                    // Botones de acción
                    _buildActionButton(
                      icon: Icons.file_upload_outlined,
                      title: 'Seleccionar Imágenes Locales',
                      subtitle: 'Escoge imágenes desde tu ordenador',
                      onTap: _selectLocalImages,
                    ),

                    const SizedBox(height: 16),

                    _buildActionButton(
                      icon: Icons.gradient_outlined,
                      title: 'Procesar en Escala de Grises',
                      subtitle: 'Convierte imágenes seleccionadas a escala de grises',
                      onTap: _processToGrayscale,
                    ),

                    const SizedBox(height: 16),

                    _buildActionButton(
                      icon: Icons.download_outlined,
                      title: 'Descargar Dataset de Ejemplo',
                      subtitle: 'Descarga imágenes de muestra (requiere permisos)',
                      onTap: _downloadSampleDataset,
                    ),

                    const SizedBox(height: 16),

                    _buildActionButton(
                      icon: Icons.info_outline,
                      title: 'Ver Guía de House-Brackmann',
                      subtitle: 'Clasificación de grados de parálisis facial',
                      onTap: _showHouseBrackmannGuide,
                    ),

                    const SizedBox(height: 32),

                    // Advertencia legal
                    _buildWarningCard(),
                  ],
                ),
              ),
            ],
          ),
        ),
    );
  }

  Widget _buildStatusCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD4C5E8),
          width: 2,
        ),
      ),
      child: Column(
        children: [
          if (_isProcessing) const CircularProgressIndicator(),
          if (_isProcessing) const SizedBox(height: 12),
          Text(
            _statusMessage,
            style: const TextStyle(
              color: Color(0xFF7B68A8),
              fontSize: 14,
            ),
            textAlign: TextAlign.center,
          ),
          if (_imagesProcessed > 0)
            Text(
              'Imágenes procesadas: $_imagesProcessed',
              style: TextStyle(
                color: const Color(0xFF7B68A8).withValues(alpha: 0.7),
                fontSize: 12,
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInfoCard({required String title, required List<String> items}) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.85),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFD4C5E8),
          width: 1.5,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Color(0xFF7B68A8),
            ),
          ),
          const SizedBox(height: 12),
          ...items.map((item) => Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text('• ', style: TextStyle(color: Color(0xFF7B68A8))),
                    Expanded(
                      child: Text(
                        item,
                        style: TextStyle(
                          color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
                          fontSize: 14,
                        ),
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String title,
    required String subtitle,
    required VoidCallback onTap,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: _isProcessing ? null : onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          padding: const EdgeInsets.all(20),
          decoration: BoxDecoration(
            color: Colors.white.withValues(alpha: 0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4C5E8),
              width: 1.5,
            ),
          ),
          child: Row(
            children: [
              Container(
                width: 50,
                height: 50,
                decoration: BoxDecoration(
                  color: const Color(0xFFB8A8D9).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(icon, color: const Color(0xFF7B68A8)),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      title,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                        color: Color(0xFF7B68A8),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      subtitle,
                      style: TextStyle(
                        fontSize: 13,
                        color: const Color(0xFF7B68A8).withValues(alpha: 0.7),
                      ),
                    ),
                  ],
                ),
              ),
              const Icon(
                Icons.chevron_right,
                color: Color(0xFFB8A8D9),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildWarningCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: const Color(0xFFFFF3E0).withValues(alpha: 0.9),
        borderRadius: BorderRadius.circular(18),
        border: Border.all(
          color: const Color(0xFFFFB74D),
          width: 2,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.warning_amber_rounded, color: Color(0xFFFF9800)),
              SizedBox(width: 8),
              Text(
                '⚖️ Aviso Legal',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  color: Color(0xFFE65100),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Text(
            '• Verifica siempre las licencias y permisos de uso\n'
            '• Cumple con HIPAA (EE.UU.) o GDPR (UE) para datos médicos\n'
            '• Anonimiza todas las imágenes (elimina metadatos)\n'
            '• Documenta la fuente de cada imagen\n'
            '• No uses imágenes generadas por IA para entrenamiento médico',
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFFE65100).withValues(alpha: 0.9),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _selectLocalImages() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Seleccionando imágenes...';
    });

    try {
      final images = await _datasetManager.selectImagesFromComputer();

      setState(() {
        _imagesProcessed = images.length;
        _statusMessage = '✅ ${images.length} imágenes seleccionadas correctamente';
        _isProcessing = false;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('${images.length} imágenes cargadas'),
            backgroundColor: const Color(0xFF9B8BC4),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error: $e';
        _isProcessing = false;
      });
    }
  }

  Future<void> _processToGrayscale() async {
    setState(() {
      _isProcessing = true;
      _statusMessage = 'Procesando a escala de grises...';
    });

    try {
      final images = await _datasetManager.selectImagesFromComputer();

      for (int i = 0; i < images.length; i++) {
        await _datasetManager.downloadGrayscaleImage(
          images[i]['data'],
          'image_${i + 1}.jpg',
        );

        setState(() {
          _imagesProcessed = i + 1;
        });
      }

      setState(() {
        _statusMessage = '✅ ${images.length} imágenes procesadas en escala de grises';
        _isProcessing = false;
      });
    } catch (e) {
      setState(() {
        _statusMessage = '❌ Error: $e';
        _isProcessing = false;
      });
    }
  }

  Future<void> _downloadSampleDataset() async {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descargar Dataset de Ejemplo'),
        content: const Text(
          'Para descargar imágenes de ejemplo, necesitas:\n\n'
          '1. Visitar repositorios médicos oficiales (Kaggle, NIH, etc.)\n'
          '2. Registrarte y aceptar términos de uso\n'
          '3. Descargar datasets con licencia apropiada\n\n'
          '¿Quieres abrir la guía de fuentes recomendadas?',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () {
              Navigator.pop(context);
              _showHouseBrackmannGuide();
            },
            child: const Text('Ver Guía'),
          ),
        ],
      ),
    );
  }

  void _showHouseBrackmannGuide() {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Escala House-Brackmann'),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              _buildGradeInfo('I', 'Normal', 'Sin asimetría visible'),
              _buildGradeInfo('II', 'Leve', 'Asimetría apenas perceptible'),
              _buildGradeInfo('III', 'Moderada', 'Asimetría obvia pero no desfigurante'),
              _buildGradeInfo('IV', 'Moderada-Severa', 'Debilidad obvia y/o asimetría desfigurante'),
              _buildGradeInfo('V', 'Severa', 'Apenas movimiento perceptible'),
              _buildGradeInfo('VI', 'Parálisis Total', 'Sin movimiento facial'),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: const Text('Cerrar'),
          ),
        ],
      ),
    );
  }

  Widget _buildGradeInfo(String grade, String name, String description) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Grado $grade - $name',
            style: const TextStyle(
              fontWeight: FontWeight.bold,
              color: Color(0xFF7B68A8),
            ),
          ),
          Text(
            description,
            style: TextStyle(
              fontSize: 13,
              color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
            ),
          ),
          const Divider(),
        ],
      ),
    );
  }
}

