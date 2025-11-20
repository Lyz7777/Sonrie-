// lib/screens/scan/multi_expression_capture_screen.dart
import 'package:flutter/material.dart';
import 'dart:html' as html;
import '../../models/facial_expression_type.dart';
import '../../services/multi_expression_analyzer_service.dart';
import '../../models/multi_expression_analysis.dart';
import 'multi_expression_result_screen.dart';

class MultiExpressionCaptureScreen extends StatefulWidget {
  const MultiExpressionCaptureScreen({super.key});

  @override
  State<MultiExpressionCaptureScreen> createState() => _MultiExpressionCaptureScreenState();
}

class _MultiExpressionCaptureScreenState extends State<MultiExpressionCaptureScreen> {
  final _analyzer = MultiExpressionAnalyzerService();
  final _capturedImages = <FacialExpressionType, html.ImageElement>{};

  FacialExpressionType _currentExpression = FacialExpressionType.rest;
  bool _isAnalyzing = false;
  String? _errorMessage;

  // Expresiones requeridas en orden
  final List<FacialExpressionType> _requiredExpressions = [
    FacialExpressionType.rest,
    FacialExpressionType.smile,
    FacialExpressionType.eyesClosed,
    FacialExpressionType.eyebrowsRaised,
  ];

  @override
  void initState() {
    super.initState();
    _initAnalyzer();
  }

  Future<void> _initAnalyzer() async {
    try {
      await _analyzer.init();
    } catch (e) {
      setState(() {
        _errorMessage = 'Error inicializando analizador: $e';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      appBar: AppBar(
        title: const Text('📸 Análisis Multi-Expresión'),
        backgroundColor: Colors.deepPurple,
        elevation: 0,
      ),
      body: _isAnalyzing
          ? _buildAnalyzingView()
          : SingleChildScrollView(
              padding: const EdgeInsets.all(20),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  _buildProgressIndicator(),
                  const SizedBox(height: 24),
                  _buildInstructionCard(),
                  const SizedBox(height: 24),
                  _buildExpressionsList(),
                  const SizedBox(height: 24),
                  if (_capturedImages.length >= 2) _buildAnalyzeButton(),
                  if (_errorMessage != null) _buildErrorMessage(),
                ],
              ),
            ),
    );
  }

  Widget _buildProgressIndicator() {
    final progress = _capturedImages.length / _requiredExpressions.length;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 10,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              Text(
                'Progreso',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.grey[800],
                ),
              ),
              Text(
                '${_capturedImages.length}/${_requiredExpressions.length}',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.deepPurple,
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: LinearProgressIndicator(
              value: progress,
              backgroundColor: Colors.grey[200],
              valueColor: AlwaysStoppedAnimation(
                progress == 1.0 ? Colors.green : Colors.deepPurple,
              ),
              minHeight: 8,
            ),
          ),
          if (_capturedImages.length >= 2)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                _capturedImages.length >= _requiredExpressions.length
                    ? '✅ ¡Todas las expresiones capturadas!'
                    : '✓ Mínimo alcanzado - Puedes analizar',
                style: TextStyle(
                  fontSize: 12,
                  color: _capturedImages.length >= _requiredExpressions.length
                      ? Colors.green
                      : Colors.orange,
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildInstructionCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.deepPurple.shade400, Colors.deepPurple.shade600],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(16),
        boxShadow: [
          BoxShadow(
            color: Colors.deepPurple.withOpacity(0.3),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          const Icon(Icons.info_outline, color: Colors.white, size: 32),
          const SizedBox(height: 12),
          const Text(
            '¿Por qué múltiples expresiones?',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.white,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 8),
          const Text(
            'Cada expresión evalúa diferentes músculos faciales. '
            'Esto permite un diagnóstico más preciso y confiable.',
            style: TextStyle(
              fontSize: 14,
              color: Colors.white,
              height: 1.4,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            decoration: BoxDecoration(
              color: Colors.white.withOpacity(0.2),
              borderRadius: BorderRadius.circular(20),
            ),
            child: const Text(
              'Mínimo requerido: 2 expresiones',
              style: TextStyle(
                fontSize: 12,
                color: Colors.white,
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildExpressionsList() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          'Captura cada expresión',
          style: TextStyle(
            fontSize: 18,
            fontWeight: FontWeight.bold,
            color: Colors.grey[800],
          ),
        ),
        const SizedBox(height: 16),
        ..._requiredExpressions.map((expr) => _buildExpressionCard(expr)),
      ],
    );
  }

  Widget _buildExpressionCard(FacialExpressionType expression) {
    final isCaptured = _capturedImages.containsKey(expression);
    final isRequired = expression == FacialExpressionType.rest ||
                       expression == FacialExpressionType.smile;

    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(
          color: isCaptured ? Colors.green : Colors.grey[300]!,
          width: 2,
        ),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.05),
            blurRadius: 8,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: () => _captureExpression(expression),
          borderRadius: BorderRadius.circular(16),
          child: Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  width: 50,
                  height: 50,
                  decoration: BoxDecoration(
                    color: isCaptured
                        ? Colors.green.withOpacity(0.1)
                        : Colors.grey[100],
                    shape: BoxShape.circle,
                  ),
                  child: Center(
                    child: Text(
                      expression.icon,
                      style: const TextStyle(fontSize: 24),
                    ),
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Row(
                        children: [
                          Text(
                            expression.name,
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          if (isRequired) ...[
                            const SizedBox(width: 8),
                            Container(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 8,
                                vertical: 2,
                              ),
                              decoration: BoxDecoration(
                                color: Colors.red.withOpacity(0.1),
                                borderRadius: BorderRadius.circular(4),
                              ),
                              child: const Text(
                                'REQUERIDO',
                                style: TextStyle(
                                  fontSize: 10,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.red,
                                ),
                              ),
                            ),
                          ],
                        ],
                      ),
                      const SizedBox(height: 4),
                      Text(
                        expression.instruction,
                        style: TextStyle(
                          fontSize: 12,
                          color: Colors.grey[600],
                          height: 1.3,
                        ),
                      ),
                    ],
                  ),
                ),
                Icon(
                  isCaptured ? Icons.check_circle : Icons.camera_alt,
                  color: isCaptured ? Colors.green : Colors.grey[400],
                  size: 28,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildAnalyzeButton() {
    return ElevatedButton(
      onPressed: _analyzeExpressions,
      style: ElevatedButton.styleFrom(
        backgroundColor: Colors.deepPurple,
        padding: const EdgeInsets.symmetric(vertical: 16),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
        ),
        elevation: 4,
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const Icon(Icons.analytics, size: 24),
          const SizedBox(width: 12),
          Text(
            'Analizar ${_capturedImages.length} Expresiones',
            style: const TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.bold,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildAnalyzingView() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          const CircularProgressIndicator(
            strokeWidth: 3,
            valueColor: AlwaysStoppedAnimation(Colors.deepPurple),
          ),
          const SizedBox(height: 24),
          const Text(
            '🔬 Analizando expresiones...',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            'Esto puede tomar unos segundos',
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Container(
      margin: const EdgeInsets.only(top: 16),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.red.shade50,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.red.shade200),
      ),
      child: Row(
        children: [
          Icon(Icons.error_outline, color: Colors.red.shade700),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              _errorMessage!,
              style: TextStyle(
                color: Colors.red.shade700,
                fontSize: 14,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _captureExpression(FacialExpressionType expression) async {
    try {
      // Crear input de archivo
      final input = html.FileUploadInputElement()..accept = 'image/*';
      input.click();

      await input.onChange.first;

      if (input.files?.isEmpty ?? true) return;

      final file = input.files!.first;
      final reader = html.FileReader();
      reader.readAsDataUrl(file);

      await reader.onLoad.first;

      final dataUrl = reader.result as String;
      final img = html.ImageElement()..src = dataUrl;

      await img.onLoad.first;

      setState(() {
        _capturedImages[expression] = img;
        _errorMessage = null;
      });

      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('✓ ${expression.name} capturada'),
            backgroundColor: Colors.green,
            duration: const Duration(seconds: 2),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error capturando imagen: $e';
      });
    }
  }

  Future<void> _analyzeExpressions() async {
    if (_capturedImages.length < 2) {
      setState(() {
        _errorMessage = 'Se requieren al menos 2 expresiones para analizar';
      });
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _errorMessage = null;
    });

    try {
      final result = await _analyzer.analyzeMultipleExpressions(_capturedImages);

      if (mounted) {
        Navigator.of(context).push(
          MaterialPageRoute(
            builder: (context) => MultiExpressionResultScreen(result: result),
          ),
        );
      }
    } catch (e) {
      setState(() {
        _errorMessage = 'Error analizando: $e';
      });
    } finally {
      setState(() {
        _isAnalyzing = false;
      });
    }
  }

  @override
  void dispose() {
    _analyzer.dispose();
    super.dispose();
  }
}

