// lib/screens/scan/multi_expression_result_screen.dart
import 'package:flutter/material.dart';
import '../../models/multi_expression_analysis.dart';
import '../../models/facial_expression_type.dart';
import '../../models/house_brackmann_grade.dart';

class MultiExpressionResultScreen extends StatelessWidget {
  final MultiExpressionAnalysis result;

  const MultiExpressionResultScreen({
    super.key,
    required this.result,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 140,
            pinned: true,
            backgroundColor: _getGradeColor(result.finalGrade),
            flexibleSpace: FlexibleSpaceBar(
              title: const Text(
                '📊 Análisis Completo',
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
                _buildSummaryCard(),
                const SizedBox(height: 20),
                _buildMetricsComparison(),
                const SizedBox(height: 20),
                _buildCriticalFindings(),
                const SizedBox(height: 20),
                _buildRecommendations(),
                const SizedBox(height: 20),
                _buildExpressionDetails(),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryCard() {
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
          Container(
            width: 100,
            height: 100,
            decoration: BoxDecoration(
              color: _getGradeColor(result.finalGrade).withOpacity(0.2),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                result.finalGrade.shortDescription,
                style: TextStyle(
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                  color: _getGradeColor(result.finalGrade),
                ),
              ),
            ),
          ),
          const SizedBox(height: 16),
          Text(
            result.finalGrade.description,
            style: const TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.grey[100],
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              children: [
                _buildInfoRow(
                  Icons.analytics_outlined,
                  'Score de asimetría',
                  '${(result.finalAsymmetryScore * 100).toStringAsFixed(1)}%',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.adjust,
                  'Lado afectado',
                  _getSideText(result.affectedSide),
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.photo_camera,
                  'Expresiones analizadas',
                  '${result.expressionCount}',
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.verified,
                  'Confianza',
                  '${(result.confidence * 100).toStringAsFixed(0)}%',
                  valueColor: result.confidence > 0.7 ? Colors.green : Colors.orange,
                ),
                const SizedBox(height: 8),
                _buildInfoRow(
                  Icons.sync,
                  'Consistencia',
                  '${(result.consistency * 100).toStringAsFixed(0)}%',
                  valueColor: result.consistency > 0.8 ? Colors.green : Colors.orange,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildInfoRow(IconData icon, String label, String value, {Color? valueColor}) {
    return Row(
      children: [
        Icon(icon, size: 18, color: Colors.grey[600]),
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
          value,
          style: TextStyle(
            fontSize: 14,
            fontWeight: FontWeight.bold,
            color: valueColor ?? Colors.black87,
          ),
        ),
      ],
    );
  }

  Widget _buildMetricsComparison() {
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
            '📈 Métricas agregadas',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Valores combinados de todas las expresiones',
            style: TextStyle(
              fontSize: 12,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 16),
          _buildMetricRow(
            'Asimetría de comisuras',
            result.aggregatedMetrics['mouth_asymmetry'] ?? 0.0,
            Icons.sentiment_satisfied,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Déficit cierre ocular',
            result.aggregatedMetrics['eye_closure_deficit'] ?? 0.0,
            Icons.visibility,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Asimetría de cejas',
            result.aggregatedMetrics['eyebrow_asymmetry'] ?? 0.0,
            Icons.face,
          ),
          const SizedBox(height: 12),
          _buildMetricRow(
            'Pliegue nasolabial',
            result.aggregatedMetrics['nasolabial_fold'] ?? 0.0,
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

  Widget _buildCriticalFindings() {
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
            '🔍 Hallazgos críticos',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...result.criticalFindings.map((finding) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: 6,
                      height: 6,
                      margin: const EdgeInsets.only(top: 6, right: 12),
                      decoration: BoxDecoration(
                        color: _getFindingSeverityColor(finding),
                        shape: BoxShape.circle,
                      ),
                    ),
                    Expanded(
                      child: Text(
                        finding,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.grey[800],
                          height: 1.4,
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

  Widget _buildRecommendations() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.blue.shade50, Colors.blue.shade100],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: Colors.blue.shade200),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.medical_services, color: Colors.blue.shade700, size: 24),
              const SizedBox(width: 12),
              Text(
                'Recomendaciones',
                style: TextStyle(
                  fontSize: 18,
                  fontWeight: FontWeight.bold,
                  color: Colors.blue.shade900,
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          ...result.recommendations.map((rec) => Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      _getRecommendationIcon(rec),
                      size: 18,
                      color: Colors.blue.shade700,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        rec,
                        style: TextStyle(
                          fontSize: 14,
                          color: Colors.blue.shade900,
                          height: 1.4,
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

  Widget _buildExpressionDetails() {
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
            '📸 Detalle por expresión',
            style: TextStyle(
              fontSize: 18,
              fontWeight: FontWeight.bold,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 16),
          ...result.expressionResults.entries.map((entry) {
            final expr = entry.key;
            final analysis = entry.value;
            return _buildExpressionDetailCard(expr, analysis);
          }),
        ],
      ),
    );
  }

  Widget _buildExpressionDetailCard(
    FacialExpressionType expression,
    dynamic analysis,
  ) {
    return Container(
      margin: const EdgeInsets.only(bottom: 12),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.grey[50],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[200]!),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                expression.icon,
                style: const TextStyle(fontSize: 24),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      expression.name,
                      style: const TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    Text(
                      'Grado ${analysis.grade.shortDescription} - ${(analysis.asymmetryScore * 100).toStringAsFixed(1)}%',
                      style: TextStyle(
                        fontSize: 12,
                        color: Colors.grey[600],
                      ),
                    ),
                  ],
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: _getGradeColor(analysis.grade).withOpacity(0.2),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Text(
                  analysis.grade.shortDescription,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: FontWeight.bold,
                    color: _getGradeColor(analysis.grade),
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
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
        return Colors.red.shade900;
    }
  }

  Color _getMetricColor(double value) {
    if (value < 0.15) return Colors.green;
    if (value < 0.35) return Colors.orange;
    return Colors.red;
  }

  Color _getFindingSeverityColor(String finding) {
    if (finding.contains('🔴')) return Colors.red;
    if (finding.contains('🟡')) return Colors.orange;
    if (finding.contains('🟢')) return Colors.green;
    return Colors.blue;
  }

  IconData _getRecommendationIcon(String rec) {
    if (rec.contains('🚨') || rec.contains('🔴')) return Icons.emergency;
    if (rec.contains('👨‍⚕️') || rec.contains('🏥')) return Icons.local_hospital;
    if (rec.contains('💪')) return Icons.fitness_center;
    if (rec.contains('📅')) return Icons.calendar_today;
    if (rec.contains('👁️')) return Icons.visibility;
    if (rec.contains('💊')) return Icons.medication;
    return Icons.check_circle_outline;
  }

  String _getSideText(String side) {
    switch (side) {
      case 'left':
        return 'Izquierdo';
      case 'right':
        return 'Derecho';
      case 'bilateral':
        return 'Bilateral';
      default:
        return 'No determinado';
    }
  }
}

