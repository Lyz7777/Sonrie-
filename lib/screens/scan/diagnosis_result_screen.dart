import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/facial_analysis_result.dart';
import '../../models/house_brackmann_grade.dart';
import '../../screens/services/supabase_service.dart';
import '../../services/storage_service.dart';

class DiagnosisResultScreen extends StatefulWidget {
  final FacialAnalysisResult result;
  final String? photoPath;
  final String? imageDataUrl;

  const DiagnosisResultScreen({
    super.key,
    required this.result,
    this.photoPath,
    this.imageDataUrl,
  });

  @override
  State<DiagnosisResultScreen> createState() => _DiagnosisResultScreenState();
}

class _DiagnosisResultScreenState extends State<DiagnosisResultScreen> {
  bool _isSaving = false;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: _getGradeColor(widget.result.grade),
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                '📊 Resultado del Diagnóstico',
                style: TextStyle(
                  fontSize: 20,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
              centerTitle: true,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.all(20),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                // Tarjeta principal de grado
                _buildGradeCard(),
                const SizedBox(height: 20),

                // Métricas detalladas
                _buildMetricsCard(),
                const SizedBox(height: 20),

                // Características detectadas
                _buildFeaturesCard(),
                const SizedBox(height: 20),

                // Disclaimer médico
                _buildDisclaimerCard(),
                const SizedBox(height: 20),

                // Botón de acción
                _buildActionButton(),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildGradeCard() {
    return Container(
      padding: const EdgeInsets.all(24),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        children: [
          // Indicador de grado
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: _getGradeColor(widget.result.grade).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                widget.result.grade.shortDescription,
                style: TextStyle(
                  fontSize: 24,
                  fontWeight: FontWeight.bold,
                  color: _getGradeColor(widget.result.grade),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            widget.result.grade.description,
            style: const TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 12),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.adjust, color: Colors.grey, size: 20),
              const SizedBox(width: 8),
              Text(
                'Lado afectado: ${_getSideText(widget.result.affectedSide)}',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(Icons.analytics_outlined, color: Colors.grey, size: 20),
              const SizedBox(width: 8),
              Text(
                'Score asimetría: ${(widget.result.asymmetryScore * 100).toStringAsFixed(1)}%',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                widget.result.confidence > 0.7
                    ? Icons.check_circle
                    : Icons.info_outline,
                color: widget.result.confidence > 0.7
                    ? Colors.green
                    : Colors.orange,
                size: 20,
              ),
              const SizedBox(width: 8),
              Text(
                'Confianza: ${(widget.result.confidence * 100).toStringAsFixed(0)}%',
                style: TextStyle(
                  fontSize: 16,
                  color: Colors.grey[700],
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Widget _buildMetricsCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '📈 Métricas detalladas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow(
            'Asimetría de comisuras',
            widget.result.metrics['mouth_asymmetry'] ?? 0.0,
            Icons.sentiment_satisfied,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Déficit cierre ocular',
            widget.result.metrics['eye_closure_deficit'] ?? 0.0,
            Icons.visibility,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Asimetría de cejas',
            widget.result.metrics['eyebrow_asymmetry'] ?? 0.0,
            Icons.face,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Pliegue nasolabial',
            widget.result.metrics['nasolabial_fold'] ?? 0.0,
            Icons.face_retouching_natural,
          ),
        ],
      ),
    );
  }

  Widget _buildMetricRow(String label, double value, IconData icon) {
    final percentage = (value * 100);
    final color = _getMetricColor(value);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Icon(icon, size: 20, color: Colors.grey[600]),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                label,
                style: TextStyle(
                  fontSize: 14,
                  color: Colors.grey[700],
                ),
              ),
            ),
            Text(
              '${percentage.toStringAsFixed(1)}%',
              style: TextStyle(
                fontSize: 14,
                fontWeight: FontWeight.bold,
                color: color,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: LinearProgressIndicator(
            value: value.clamp(0.0, 1.0),
            backgroundColor: Colors.grey[200],
            valueColor: AlwaysStoppedAnimation(color),
            minHeight: 8,
          ),
        ),
      ],
    );
  }

  Widget _buildFeaturesCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.08),
            blurRadius: 15,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            '🔍 Características detectadas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 12),
          ...widget.result.detectedFeatures.map((feature) => Padding(
                padding: const EdgeInsets.only(bottom: 8),
                child: Row(
                  children: [
                    const Icon(Icons.check_circle, color: Colors.green, size: 20),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        feature,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[700],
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

  Widget _buildDisclaimerCard() {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.orange[50],
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: Colors.orange[200]!),
      ),
      child: Row(
        children: [
          Icon(Icons.warning_amber_rounded, color: Colors.orange[700], size: 28),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              'Este resultado es orientativo. Consulta con un profesional médico para un diagnóstico preciso.',
              style: TextStyle(
                fontSize: 13,
                color: Colors.orange[900],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton(
        onPressed: _isSaving ? null : _saveAndContinue,
        style: ElevatedButton.styleFrom(
          backgroundColor: const Color(0xFF9b59b6),
          disabledBackgroundColor: Colors.grey[300],
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
          elevation: 4,
        ),
        child: _isSaving
            ? const SizedBox(
                height: 24,
                width: 24,
                child: CircularProgressIndicator(
                  color: Colors.white,
                  strokeWidth: 2,
                ),
              )
            : const Text(
                'Ver Plan de Ejercicios',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
      ),
    );
  }

  Future<void> _saveAndContinue() async {
    setState(() => _isSaving = true);

    try {
      final supabase = SupabaseService().client;
      final userId = supabase.auth.currentUser?.id;

      if (userId == null) {
        throw Exception('Usuario no autenticado');
      }

      // Subir foto si existe
      String? photoUrl;
      if (widget.photoPath != null) {
        photoUrl = await StorageService().uploadDiagnosisPhoto(
          userId: userId,
          filePath: widget.photoPath!,
        );
      }

      // Guardar diagnóstico en Supabase
      await supabase.from('diagnosticos').insert({
        'user_id': userId,
        'house_brackmann_grade': widget.result.grade.index + 1,
        'asymmetry_score': widget.result.asymmetryScore,
        'affected_side': widget.result.affectedSide,
        'metrics': widget.result.metrics,
        'photo_path': photoUrl,
        'confidence': widget.result.confidence,
        'is_genuine_paralysis': widget.result.isGenuineParalysis,
        'detected_features': widget.result.detectedFeatures,
      });

      if (!mounted) return;

      // Navegar a plan de ejercicios
      context.push('/rehab/plan', extra: widget.result);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al guardar: $e'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) {
        setState(() => _isSaving = false);
      }
    }
  }

  Color _getGradeColor(HouseBrackmannGrade grade) {
    switch (grade) {
      case HouseBrackmannGrade.I:
        return Colors.green;
      case HouseBrackmannGrade.II:
        return Colors.lightGreen;
      case HouseBrackmannGrade.III:
        return Colors.orange;
      case HouseBrackmannGrade.IV:
        return Colors.deepOrange;
      case HouseBrackmannGrade.V:
        return Colors.red;
      case HouseBrackmannGrade.VI:
        return Colors.red[900]!;
    }
  }

  Color _getMetricColor(double value) {
    if (value < 0.15) return Colors.green;
    if (value < 0.30) return Colors.orange;
    return Colors.red;
  }

  String _getSideText(String side) {
    switch (side) {
      case 'left':
        return 'Izquierdo';
      case 'right':
        return 'Derecho';
      case 'bilateral':
        return 'Bilateral';
      case 'none':
        return 'Ninguno';
      default:
        return side;
    }
  }
}

