// lib/screens/dataset/dataset_training_screen.dart
import 'dart:html' as html;
import 'package:flutter/material.dart';
import '../../services/dataset_training_service.dart';
import '../services/app_header.dart';

class DatasetTrainingScreen extends StatefulWidget {
  const DatasetTrainingScreen({super.key});

  @override
  State<DatasetTrainingScreen> createState() => _DatasetTrainingScreenState();
}

class _DatasetTrainingScreenState extends State<DatasetTrainingScreen> {
  final _trainingService = DatasetTrainingService();

  bool _isLoading = false;
  bool _isCalculating = false;
  Map<String, dynamic>? _summary;
  Map<String, dynamic>? _statistics;

  String _selectedClassification = 'normal';
  int _selectedGrade = 1;
  String _selectedSide = 'none';
  String _notes = '';

  @override
  void initState() {
    super.initState();
    _initService();
  }

  Future<void> _initService() async {
    await _trainingService.init();
    _loadSummary();
    _loadStatistics();
  }

  Future<void> _loadSummary() async {
    final summary = await _trainingService.getDatasetSummary();
    setState(() {
      _summary = summary;
    });
  }

  Future<void> _loadStatistics() async {
    final stats = await _trainingService.getActiveStatistics();
    setState(() {
      _statistics = stats;
    });
  }

  Future<void> _uploadImages() async {
    final uploadInput = html.FileUploadInputElement()..accept = 'image/*'..multiple = true;
    uploadInput.click();

    uploadInput.onChange.listen((e) async {
      final files = uploadInput.files;
      if (files == null || files.isEmpty) return;

      setState(() => _isLoading = true);

      int success = 0;
      int failed = 0;

      for (final file in files) {
        try {
          final reader = html.FileReader();
          reader.readAsArrayBuffer(file);

          await reader.onLoad.first;

          final bytes = reader.result as List<int>;

          final result = await _trainingService.uploadToDataset(
            imagePath: file.name,
            imageBytes: bytes,
            classification: _selectedClassification,
            houseBrackmannGrade: _selectedGrade,
            affectedSide: _selectedSide,
            notes: _notes.isNotEmpty ? _notes : null,
            isTrainingSet: true,
          );

          if (result['success'] == true) {
            success++;
          } else {
            failed++;
          }
        } catch (e) {
          failed++;
          print('Error procesando ${file.name}: $e');
        }
      }

      setState(() => _isLoading = false);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✅ Subidas: $success | ❌ Fallidas: $failed'),
            backgroundColor: success > 0 ? Colors.green : Colors.red,
          ),
        );

        _loadSummary();
      }
    });
  }

  Future<void> _calculateStatistics() async {
    setState(() => _isCalculating = true);

    final result = await _trainingService.calculateDatasetStatistics();

    setState(() => _isCalculating = false);

    if (mounted) {
      if (result['success'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text(result['message'] ?? 'Estadísticas calculadas'),
            backgroundColor: Colors.green,
          ),
        );
        _loadSummary();
        _loadStatistics();
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Error: ${result['error']}'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(
        title: 'Entrenamiento del Modelo',
        showBackButton: true,
        gradientColors: [Color(0xFFB8A8D9), Color(0xFF9B8BC4)],
      ),
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFD4C5E8), Color(0xFFE8DDF5), Color(0xFFF5F0FF)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Resumen del Dataset
              _buildSummaryCard(),

              const SizedBox(height: 24),

              // Estadísticas Actuales
              _buildStatisticsCard(),

              const SizedBox(height: 24),

              // Subir Imágenes
              _buildUploadCard(),

              const SizedBox(height: 24),

              // Botón de Calcular
              _buildCalculateButton(),

              const SizedBox(height: 24),

              // Gestión de Almacenamiento Local
              _buildStorageManagementCard(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStorageManagementCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8A8D9).withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.storage, color: Color(0xFFB8A8D9), size: 24),
              SizedBox(width: 12),
              Text(
                'Almacenamiento Local',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7B68A8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          Text(
            '💾 Todo el dataset se almacena localmente en tu navegador',
            style: TextStyle(
              fontSize: 14,
              color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
            ),
          ),

          const SizedBox(height: 20),

          // Botones de gestión
          Row(
            children: [
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _exportDataset,
                  icon: const Icon(Icons.download),
                  label: const Text('Exportar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.green,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: ElevatedButton.icon(
                  onPressed: _importDataset,
                  icon: const Icon(Icons.upload),
                  label: const Text('Importar'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.blue,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(vertical: 12),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                ),
              ),
            ],
          ),

          const SizedBox(height: 12),

          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _clearDataset,
              icon: const Icon(Icons.delete_forever),
              label: const Text('Limpiar Todo el Dataset'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.red.shade400,
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 12),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _exportDataset() async {
    try {
      final jsonData = await _trainingService.exportDatasetToJson();

      // Crear archivo y descargarlo
      final blob = html.Blob([jsonData], 'application/json');
      final url = html.Url.createObjectUrlFromBlob(blob);
      final anchor = html.AnchorElement()
        ..href = url
        ..download = 'sonrie_dataset_${DateTime.now().millisecondsSinceEpoch}.json'
        ..click();

      html.Url.revokeObjectUrl(url);

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Dataset exportado correctamente'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Error exportando: $e'),
            backgroundColor: Colors.red,
          ),
        );
      }
    }
  }

  Future<void> _importDataset() async {
    final uploadInput = html.FileUploadInputElement()..accept = 'application/json';
    uploadInput.click();

    uploadInput.onChange.listen((e) async {
      final files = uploadInput.files;
      if (files == null || files.isEmpty) return;

      final file = files[0];
      final reader = html.FileReader();
      reader.readAsText(file);

      await reader.onLoad.first;

      try {
        final jsonData = reader.result as String;
        await _trainingService.importDatasetFromJson(jsonData);

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Dataset importado correctamente'),
              backgroundColor: Colors.green,
            ),
          );

          _loadSummary();
          _loadStatistics();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error importando: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    });
  }

  Future<void> _clearDataset() async {
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('⚠️ Confirmar'),
        content: const Text(
          '¿Estás seguro de que quieres eliminar TODO el dataset?\n\n'
          'Esta acción NO se puede deshacer.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Eliminar Todo'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      try {
        await _trainingService.clearDataset();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('✅ Dataset limpiado completamente'),
              backgroundColor: Colors.green,
            ),
          );

          _loadSummary();
          _loadStatistics();
        }
      } catch (e) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(
              content: Text('❌ Error: $e'),
              backgroundColor: Colors.red,
            ),
          );
        }
      }
    }
  }

  Widget _buildSummaryCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8A8D9).withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFB8A8D9).withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: const Icon(
                  Icons.dataset,
                  color: Color(0xFFB8A8D9),
                  size: 28,
                ),
              ),
              const SizedBox(width: 16),
              const Text(
                'Resumen del Dataset',
                style: TextStyle(
                  fontSize: 22,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7B68A8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          if (_summary == null)
            const Center(child: CircularProgressIndicator())
          else ...[
            _buildStatRow('Total de Imágenes', '${_summary!['total_images'] ?? 0}', Icons.image),
            _buildStatRow('Normales', '${_summary!['normal_images'] ?? 0}', Icons.check_circle, Colors.green),
            _buildStatRow('Con Parálisis', '${_summary!['paralysis_images'] ?? 0}', Icons.warning, Colors.orange),
            _buildStatRow('Verificadas', '${_summary!['verified_images'] ?? 0}', Icons.verified, Colors.blue),

            const Divider(height: 24),

            Row(
              children: [
                Icon(
                  _summary!['has_statistics'] == true ? Icons.check_circle : Icons.error,
                  color: _summary!['has_statistics'] == true ? Colors.green : Colors.red,
                  size: 20,
                ),
                const SizedBox(width: 8),
                Text(
                  _summary!['has_statistics'] == true
                      ? 'Estadísticas Activas'
                      : 'Sin Estadísticas',
                  style: TextStyle(
                    color: _summary!['has_statistics'] == true ? Colors.green : Colors.red,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildStatRow(String label, String value, IconData icon, [Color? color]) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          Icon(icon, size: 20, color: color ?? const Color(0xFF7B68A8)),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
              ),
            ),
          ),
          Text(
            value,
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w700,
              color: Color(0xFF7B68A8),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildStatisticsCard() {
    if (_statistics == null) return const SizedBox.shrink();

    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8A8D9).withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.analytics, color: Color(0xFFB8A8D9), size: 24),
              SizedBox(width: 12),
              Text(
                'Valores de Referencia Actuales',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7B68A8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),

          _buildMetricRow('Boca', _statistics!['mouth_asymmetry_mean'], _statistics!['mouth_asymmetry_std']),
          _buildMetricRow('Ojos', _statistics!['eye_closure_mean'], _statistics!['eye_closure_std']),
          _buildMetricRow('Cejas', _statistics!['eyebrow_asymmetry_mean'], _statistics!['eyebrow_asymmetry_std']),
          _buildMetricRow('Nasolabial', _statistics!['nasolabial_fold_mean'], _statistics!['nasolabial_fold_std']),

          const SizedBox(height: 12),
          Text(
            'Basado en ${_statistics!['normal_images']} imágenes normales',
            style: TextStyle(
              fontSize: 12,
              color: const Color(0xFF7B68A8).withValues(alpha: 0.6),
              fontStyle: FontStyle.italic,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, dynamic mean, dynamic std) {
    final meanValue = (mean as num?)?.toDouble() ?? 0.0;
    final stdValue = (std as num?)?.toDouble() ?? 0.0;

    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          Expanded(
            flex: 2,
            child: Text(
              label,
              style: const TextStyle(fontSize: 14, color: Color(0xFF7B68A8)),
            ),
          ),
          Expanded(
            flex: 3,
            child: Text(
              'μ=${meanValue.toStringAsFixed(4)} σ=${stdValue.toStringAsFixed(4)}',
              style: TextStyle(
                fontSize: 13,
                fontFamily: 'monospace',
                color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildUploadCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8A8D9).withValues(alpha: 0.2),
            blurRadius: 15,
            offset: const Offset(0, 5),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Row(
            children: [
              Icon(Icons.upload_file, color: Color(0xFFB8A8D9), size: 24),
              SizedBox(width: 12),
              Text(
                'Subir Imágenes al Dataset',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.w700,
                  color: Color(0xFF7B68A8),
                ),
              ),
            ],
          ),
          const SizedBox(height: 20),

          // Clasificación
          _buildDropdown(
            'Clasificación',
            _selectedClassification,
            ['normal', 'leve', 'moderada', 'severa', 'muy_severa'],
            (value) => setState(() {
              _selectedClassification = value!;
              _selectedGrade = _selectedClassification == 'normal' ? 1
                  : _selectedClassification == 'leve' ? 2
                  : _selectedClassification == 'moderada' ? 3
                  : _selectedClassification == 'severa' ? 5 : 6;
            }),
          ),

          const SizedBox(height: 16),

          // Grado House-Brackmann
          _buildDropdown(
            'Grado House-Brackmann',
            _selectedGrade.toString(),
            ['1', '2', '3', '4', '5', '6'],
            (value) => setState(() => _selectedGrade = int.parse(value!)),
          ),

          const SizedBox(height: 16),

          // Lado Afectado
          _buildDropdown(
            'Lado Afectado',
            _selectedSide,
            ['none', 'left', 'right', 'bilateral'],
            (value) => setState(() => _selectedSide = value!),
          ),

          const SizedBox(height: 16),

          // Notas
          TextField(
            decoration: InputDecoration(
              labelText: 'Notas (opcional)',
              border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
              filled: true,
              fillColor: const Color(0xFFF5F0FF),
            ),
            maxLines: 2,
            onChanged: (value) => _notes = value,
          ),

          const SizedBox(height: 20),

          // Botón de Subir
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isLoading ? null : _uploadImages,
              icon: _isLoading
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2, color: Colors.white),
                    )
                  : const Icon(Icons.cloud_upload),
              label: Text(_isLoading ? 'Subiendo...' : 'Seleccionar y Subir Imágenes'),
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFB8A8D9),
                foregroundColor: Colors.white,
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDropdown(
    String label,
    String value,
    List<String> items,
    void Function(String?) onChanged,
  ) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7B68A8),
          ),
        ),
        const SizedBox(height: 8),
        DropdownButtonFormField<String>(
          value: value,
          items: items.map((item) => DropdownMenuItem(value: item, child: Text(item))).toList(),
          onChanged: onChanged,
          decoration: InputDecoration(
            border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)),
            filled: true,
            fillColor: const Color(0xFFF5F0FF),
          ),
        ),
      ],
    );
  }

  Widget _buildCalculateButton() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFFB8A8D9), Color(0xFF9B8BC4)],
        ),
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: const Color(0xFFB8A8D9).withValues(alpha: 0.4),
            blurRadius: 20,
            offset: const Offset(0, 8),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.analytics_outlined, color: Colors.white, size: 48),
          const SizedBox(height: 16),
          const Text(
            'Calcular Estadísticas del Dataset',
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w700,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          Text(
            'Analiza todas las imágenes normales y actualiza los valores de referencia',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white.withValues(alpha: 0.9),
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 20),
          SizedBox(
            width: double.infinity,
            child: ElevatedButton.icon(
              onPressed: _isCalculating ? null : _calculateStatistics,
              icon: _isCalculating
                  ? const SizedBox(
                      width: 20,
                      height: 20,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : const Icon(Icons.calculate),
              label: Text(_isCalculating ? 'Calculando...' : 'Calcular Ahora'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.white,
                foregroundColor: const Color(0xFFB8A8D9),
                padding: const EdgeInsets.symmetric(vertical: 16),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

