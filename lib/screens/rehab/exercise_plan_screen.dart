import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../models/facial_analysis_result.dart';
import '../../models/exercise.dart';
import '../../services/exercise_service.dart';

class ExercisePlanScreen extends StatefulWidget {
  final FacialAnalysisResult? diagnosis;

  const ExercisePlanScreen({super.key, this.diagnosis});

  @override
  State<ExercisePlanScreen> createState() => _ExercisePlanScreenState();
}

class _ExercisePlanScreenState extends State<ExercisePlanScreen> {
  late List<Exercise> _exercises;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadExercises();
  }

  void _loadExercises() {
    setState(() => _isLoading = true);

    if (widget.diagnosis != null) {
      _exercises = ExerciseService().recommendExercises(widget.diagnosis!);
    } else {
      // Si no hay diagnóstico, mostrar ejercicios generales
      _exercises = ExerciseService().getAllExercises().take(6).toList();
    }

    setState(() => _isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) {
      return const Scaffold(
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            expandedHeight: 120,
            pinned: true,
            backgroundColor: const Color(0xFF9b59b6),
            flexibleSpace: const FlexibleSpaceBar(
              title: Text(
                '💪 Tu Plan Personalizado',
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
                if (widget.diagnosis != null) _buildDiagnosisSummary(),
                if (widget.diagnosis != null) const SizedBox(height: 20),

                _buildPlanInfo(),
                const SizedBox(height: 24),

                const Text(
                  'Ejercicios recomendados',
                  style: TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
                const SizedBox(height: 16),

                ..._exercises.map((exercise) => _ExerciseCard(
                      exercise: exercise,
                      onStart: () => _startExercise(exercise),
                    )),

                const SizedBox(height: 24),
                _buildScheduleButton(),
                const SizedBox(height: 40),
              ]),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildDiagnosisSummary() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        gradient: LinearGradient(
          colors: [Colors.purple[100]!, Colors.blue[50]!],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          const Text(
            'Basado en tu diagnóstico:',
            style: TextStyle(
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: Colors.black87,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            '${widget.diagnosis!.grade.description} - Lado ${_getSideText(widget.diagnosis!.affectedSide)}',
            style: const TextStyle(
              fontSize: 14,
              color: Colors.black54,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlanInfo() {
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
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceAround,
        children: [
          _InfoColumn(
            icon: Icons.calendar_today,
            value: '4x',
            label: 'por semana',
          ),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          _InfoColumn(
            icon: Icons.timer_outlined,
            value: '20 min',
            label: 'por sesión',
          ),
          Container(width: 1, height: 40, color: Colors.grey[300]),
          _InfoColumn(
            icon: Icons.fitness_center,
            value: '${_exercises.length}',
            label: 'ejercicios',
          ),
        ],
      ),
    );
  }

  Widget _buildScheduleButton() {
    return SizedBox(
      width: double.infinity,
      height: 56,
      child: ElevatedButton.icon(
        onPressed: () => context.push('/calendar'),
        style: ElevatedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: const Color(0xFF9b59b6),
          side: const BorderSide(color: Color(0xFF9b59b6), width: 2),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(16),
          ),
        ),
        icon: const Icon(Icons.calendar_month),
        label: const Text(
          '📅 Programar en Calendario',
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ),
    );
  }

  void _startExercise(Exercise exercise) {
    context.push('/rehab/session', extra: exercise);
  }

  String _getSideText(String side) {
    switch (side) {
      case 'left':
        return 'izquierdo';
      case 'right':
        return 'derecho';
      case 'bilateral':
        return 'bilateral';
      default:
        return side;
    }
  }
}

class _ExerciseCard extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onStart;

  const _ExerciseCard({
    required this.exercise,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withOpacity(0.06),
            blurRadius: 12,
            offset: const Offset(0, 2),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              _RegionIcon(region: exercise.targetRegion),
              const SizedBox(width: 12),
              Expanded(
                child: Text(
                  exercise.name,
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                    color: Colors.black87,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          Text(
            exercise.description,
            style: TextStyle(
              fontSize: 14,
              color: Colors.grey[600],
            ),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _DifficultyBadge(difficulty: exercise.difficulty),
              const SizedBox(width: 12),
              Icon(Icons.timer_outlined, size: 16, color: Colors.grey[600]),
              const SizedBox(width: 4),
              Text(
                '${exercise.duration.inSeconds}s × ${exercise.repetitions} reps',
                style: TextStyle(
                  fontSize: 13,
                  color: Colors.grey[600],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          SizedBox(
            width: double.infinity,
            height: 48,
            child: ElevatedButton(
              onPressed: onStart,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFF9b59b6),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
                elevation: 2,
              ),
              child: const Text(
                'Iniciar',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoColumn extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _InfoColumn({
    required this.icon,
    required this.value,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        Icon(icon, color: const Color(0xFF9b59b6), size: 28),
        const SizedBox(height: 8),
        Text(
          value,
          style: const TextStyle(
            fontSize: 20,
            fontWeight: FontWeight.bold,
            color: Colors.black87,
          ),
        ),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: Colors.grey[600],
          ),
        ),
      ],
    );
  }
}

class _RegionIcon extends StatelessWidget {
  final FacialRegion region;

  const _RegionIcon({required this.region});

  @override
  Widget build(BuildContext context) {
    IconData icon;
    Color color;

    switch (region) {
      case FacialRegion.frontal:
        icon = Icons.face_retouching_natural;
        color = Colors.blue;
        break;
      case FacialRegion.ocular:
        icon = Icons.visibility;
        color = Colors.green;
        break;
      case FacialRegion.cheek:
        icon = Icons.face;
        color = Colors.orange;
        break;
      case FacialRegion.mouth:
        icon = Icons.sentiment_satisfied;
        color = Colors.pink;
        break;
      case FacialRegion.full:
        icon = Icons.face_retouching_natural;
        color = Colors.purple;
        break;
    }

    return Container(
      padding: const EdgeInsets.all(10),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, color: color, size: 24),
    );
  }
}

class _DifficultyBadge extends StatelessWidget {
  final Difficulty difficulty;

  const _DifficultyBadge({required this.difficulty});

  @override
  Widget build(BuildContext context) {
    Color color;
    String text;

    switch (difficulty) {
      case Difficulty.beginner:
        color = Colors.green;
        text = 'Principiante';
        break;
      case Difficulty.intermediate:
        color = Colors.orange;
        text = 'Intermedio';
        break;
      case Difficulty.advanced:
        color = Colors.red;
        text = 'Avanzado';
        break;
    }

    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      decoration: BoxDecoration(
        color: color.withOpacity(0.1),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: color.withOpacity(0.3)),
      ),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 12,
          fontWeight: FontWeight.w600,
          color: color,
        ),
      ),
    );
  }
}

