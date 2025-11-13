import 'package:flutter/material.dart';
import 'package:camera/camera.dart';
import 'dart:async';
import '../../models/exercise.dart';
import '../../screens/services/supabase_service.dart';

enum SessionPhase { instructions, countdown, active, complete }

class ExerciseSessionScreen extends StatefulWidget {
  final Exercise exercise;

  const ExerciseSessionScreen({super.key, required this.exercise});

  @override
  State<ExerciseSessionScreen> createState() => _ExerciseSessionScreenState();
}

class _ExerciseSessionScreenState extends State<ExerciseSessionScreen> {
  SessionPhase _phase = SessionPhase.instructions;
  int _currentRep = 0;
  double _qualityScore = 0.0;
  CameraController? _camera;

  @override
  void dispose() {
    _camera?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    switch (_phase) {
      case SessionPhase.instructions:
        return _InstructionsView(
          exercise: widget.exercise,
          onStart: () => setState(() => _phase = SessionPhase.countdown),
        );
      case SessionPhase.countdown:
        return _CountdownView(
          onComplete: () => _startActiveSession(),
        );
      case SessionPhase.active:
        return _ActiveSessionView(
          exercise: widget.exercise,
          camera: _camera,
          currentRep: _currentRep,
          onRepComplete: _handleRepComplete,
          onPause: () => Navigator.pop(context),
        );
      case SessionPhase.complete:
        return _CompletionView(
          exercise: widget.exercise,
          repsCompleted: _currentRep,
          qualityScore: _qualityScore,
        );
    }
  }

  Future<void> _startActiveSession() async {
    try {
      final cameras = await availableCameras();
      final frontCamera = cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => cameras.first,
      );

      _camera = CameraController(
        frontCamera,
        ResolutionPreset.medium,
        enableAudio: false,
      );

      await _camera!.initialize();
      setState(() => _phase = SessionPhase.active);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al iniciar cámara: $e')),
      );
    }
  }

  void _handleRepComplete() {
    setState(() {
      _currentRep++;
      _qualityScore = (_qualityScore * (_currentRep - 1) + 0.85) / _currentRep;

      if (_currentRep >= widget.exercise.repetitions) {
        _phase = SessionPhase.complete;
        _camera?.dispose();
        _camera = null;
      }
    });
  }
}

class _InstructionsView extends StatelessWidget {
  final Exercise exercise;
  final VoidCallback onStart;

  const _InstructionsView({
    required this.exercise,
    required this.onStart,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Padding(
              padding: const EdgeInsets.all(16),
              child: Row(
                children: [
                  IconButton(
                    onPressed: () => Navigator.pop(context),
                    icon: const Icon(Icons.close),
                  ),
                  Expanded(
                    child: Text(
                      exercise.name,
                      style: const TextStyle(
                        fontSize: 20,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Video placeholder
            Expanded(
              flex: 2,
              child: Container(
                margin: const EdgeInsets.all(20),
                decoration: BoxDecoration(
                  color: Colors.black12,
                  borderRadius: BorderRadius.circular(16),
                ),
                child: const Center(
                  child: Icon(
                    Icons.play_circle_outline,
                    size: 80,
                    color: Colors.grey,
                  ),
                ),
              ),
            ),

            // Instrucciones
            Expanded(
              flex: 3,
              child: Container(
                width: double.infinity,
                padding: const EdgeInsets.all(24),
                decoration: const BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.vertical(
                    top: Radius.circular(30),
                  ),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    const Text(
                      'Instrucciones',
                      style: TextStyle(
                        fontSize: 24,
                        fontWeight: FontWeight.bold,
                      ),
                    ),
                    const SizedBox(height: 20),
                    Expanded(
                      child: ListView.builder(
                        itemCount: exercise.instructions.length,
                        itemBuilder: (context, index) => _InstructionStep(
                          number: index + 1,
                          text: exercise.instructions[index],
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    // Info
                    Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: Colors.purple[50],
                        borderRadius: BorderRadius.circular(12),
                      ),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.spaceAround,
                        children: [
                          _InfoPill(
                            icon: Icons.timer_outlined,
                            text: '${exercise.duration.inSeconds}s',
                          ),
                          _InfoPill(
                            icon: Icons.repeat,
                            text: '${exercise.repetitions} reps',
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 24),
                    // Botón
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: onStart,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: const Color(0xFF9b59b6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Empezar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Colors.white,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _InstructionStep extends StatelessWidget {
  final int number;
  final String text;

  const _InstructionStep({required this.number, required this.text});

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Container(
            width: 32,
            height: 32,
            decoration: BoxDecoration(
              color: const Color(0xFF9b59b6),
              shape: BoxShape.circle,
            ),
            child: Center(
              child: Text(
                '$number',
                style: const TextStyle(
                  color: Colors.white,
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                ),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: const TextStyle(
                fontSize: 15,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _InfoPill extends StatelessWidget {
  final IconData icon;
  final String text;

  const _InfoPill({required this.icon, required this.text});

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Icon(icon, color: const Color(0xFF9b59b6)),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

class _CountdownView extends StatefulWidget {
  final VoidCallback onComplete;

  const _CountdownView({required this.onComplete});

  @override
  State<_CountdownView> createState() => _CountdownViewState();
}

class _CountdownViewState extends State<_CountdownView> {
  int _countdown = 3;

  @override
  void initState() {
    super.initState();
    _startCountdown();
  }

  void _startCountdown() {
    Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 1) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
        widget.onComplete();
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.black,
      body: Center(
        child: TweenAnimationBuilder<double>(
          tween: Tween(begin: 0.0, end: 1.0),
          duration: const Duration(milliseconds: 800),
          builder: (context, value, child) {
            return Transform.scale(
              scale: value,
              child: Text(
                '$_countdown',
                style: const TextStyle(
                  fontSize: 120,
                  fontWeight: FontWeight.bold,
                  color: Colors.white,
                ),
              ),
            );
          },
        ),
      ),
    );
  }
}

class _ActiveSessionView extends StatefulWidget {
  final Exercise exercise;
  final CameraController? camera;
  final int currentRep;
  final VoidCallback onRepComplete;
  final VoidCallback onPause;

  const _ActiveSessionView({
    required this.exercise,
    required this.camera,
    required this.currentRep,
    required this.onRepComplete,
    required this.onPause,
  });

  @override
  State<_ActiveSessionView> createState() => _ActiveSessionViewState();
}

class _ActiveSessionViewState extends State<_ActiveSessionView> {
  double _amplitude = 0.0;
  bool _isCorrect = false;
  String _feedback = 'Comienza el ejercicio...';
  Timer? _repTimer;

  @override
  void initState() {
    super.initState();
    _startRepTimer();
  }

  void _startRepTimer() {
    _repTimer = Timer(widget.exercise.duration, () {
      widget.onRepComplete();
    });

    // Simular progreso
    Timer.periodic(const Duration(milliseconds: 500), (timer) {
      if (!mounted) {
        timer.cancel();
        return;
      }

      setState(() {
        _amplitude = (timer.tick % 20) / 20;
        _isCorrect = _amplitude > 0.3;
        _feedback = _isCorrect
            ? '💚 ¡Muy bien! Mantén la posición'
            : '⚠️ Aumenta la intensidad';
      });
    });
  }

  @override
  void dispose() {
    _repTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.camera == null || !widget.camera!.value.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(child: CircularProgressIndicator()),
      );
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          // Vista de cámara
          Positioned.fill(
            child: CameraPreview(widget.camera!),
          ),

          // Header con contador
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Column(
                children: [
                  Text(
                    'Rep ${widget.currentRep + 1}/${widget.exercise.repetitions}',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      shadows: [
                        Shadow(
                          color: Colors.black54,
                          blurRadius: 8,
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 40),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: LinearProgressIndicator(
                        value: _amplitude,
                        backgroundColor: Colors.white.withOpacity(0.3),
                        valueColor: AlwaysStoppedAnimation(
                          _isCorrect ? Colors.green : Colors.orange,
                        ),
                        minHeight: 12,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),

          // Feedback
          Positioned(
            bottom: 200,
            left: 0,
            right: 0,
            child: Center(
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 16),
                decoration: BoxDecoration(
                  color: _isCorrect
                      ? Colors.green.withOpacity(0.9)
                      : Colors.orange.withOpacity(0.9),
                  borderRadius: BorderRadius.circular(30),
                ),
                child: Text(
                  _feedback,
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 18,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ),
          ),

          // Botón de pausa
          Positioned(
            bottom: 60,
            left: 0,
            right: 0,
            child: Center(
              child: FloatingActionButton(
                onPressed: widget.onPause,
                backgroundColor: Colors.white,
                child: const Icon(Icons.pause, color: Color(0xFF9b59b6)),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CompletionView extends StatelessWidget {
  final Exercise exercise;
  final int repsCompleted;
  final double qualityScore;

  const _CompletionView({
    required this.exercise,
    required this.repsCompleted,
    required this.qualityScore,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFF9b59b6), Color(0xFF8e44ad)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              const Icon(
                Icons.celebration,
                size: 100,
                color: Colors.white,
              ),
              const SizedBox(height: 24),
              const Text(
                '¡Excelente trabajo!',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 32,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(height: 16),
              Text(
                'Completaste ${exercise.name}',
                textAlign: TextAlign.center,
                style: TextStyle(
                  color: Colors.white.withOpacity(0.9),
                  fontSize: 18,
                ),
              ),
              const SizedBox(height: 40),
              Container(
                margin: const EdgeInsets.symmetric(horizontal: 32),
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: Colors.white.withOpacity(0.2),
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    _StatRow(
                      icon: Icons.repeat,
                      label: 'Repeticiones',
                      value: '$repsCompleted/${exercise.repetitions}',
                    ),
                    const SizedBox(height: 16),
                    _StatRow(
                      icon: Icons.timer_outlined,
                      label: 'Duración',
                      value: '${exercise.duration.inSeconds}s',
                    ),
                    const SizedBox(height: 16),
                    _StatRow(
                      icon: Icons.star,
                      label: 'Calidad',
                      value: '${(qualityScore * 100).toInt()}%',
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 40),
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 32),
                child: Column(
                  children: [
                    SizedBox(
                      width: double.infinity,
                      height: 56,
                      child: ElevatedButton(
                        onPressed: () async {
                          await _saveSession(context, exercise, repsCompleted, qualityScore);
                          if (!context.mounted) return;
                          Navigator.of(context).pop();
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white,
                          foregroundColor: const Color(0xFF9b59b6),
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(16),
                          ),
                        ),
                        child: const Text(
                          'Continuar',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 16),
                    TextButton(
                      onPressed: () {
                        Navigator.of(context).pushReplacement(
                          MaterialPageRoute(
                            builder: (_) => ExerciseSessionScreen(
                              exercise: exercise,
                            ),
                          ),
                        );
                      },
                      child: const Text(
                        'Repetir ejercicio',
                        style: TextStyle(
                          color: Colors.white,
                          fontSize: 16,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _saveSession(
    BuildContext context,
    Exercise exercise,
    int repsCompleted,
    double qualityScore,
  ) async {
    final supabase = SupabaseService().client;
    final userId = supabase.auth.currentUser?.id;

    if (userId == null) return;

    try {
      await supabase.from('ejercicios_completados').insert({
        'user_id': userId,
        'exercise_id': exercise.id,
        'completed_at': DateTime.now().toIso8601String(),
        'duration_seconds': exercise.duration.inSeconds,
        'repetitions_completed': repsCompleted,
        'quality_score': qualityScore,
        'metrics': {
          'avg_amplitude': qualityScore,
          'target_region': exercise.targetRegion.name,
        },
      });
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al guardar: $e')),
      );
    }
  }
}

class _StatRow extends StatelessWidget {
  final IconData icon;
  final String label;
  final String value;

  const _StatRow({
    required this.icon,
    required this.label,
    required this.value,
  });

  @override
  Widget build(BuildContext context) {
    return Row(
      mainAxisAlignment: MainAxisAlignment.spaceBetween,
      children: [
        Row(
          children: [
            Icon(icon, color: Colors.white, size: 24),
            const SizedBox(width: 12),
            Text(
              label,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
        Text(
          value,
          style: const TextStyle(
            color: Colors.white,
            fontSize: 18,
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}

