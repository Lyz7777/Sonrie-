import '../models/exercise.dart';
import '../models/facial_analysis_result.dart';
import '../models/house_brackmann_grade.dart';

class ExerciseService {
  static final ExerciseService _instance = ExerciseService._();
  ExerciseService._();
  factory ExerciseService() => _instance;

  // Catálogo completo de ejercicios
  final List<Exercise> _exercises = [
    // EJERCICIOS DE REGIÓN FRONTAL (cejas/frente)
    Exercise(
      id: 'frontal_01',
      name: 'Elevación de Cejas Asistida',
      targetRegion: FacialRegion.frontal,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 30),
      repetitions: 10,
      instructions: [
        'Coloca tus dedos índice y medio sobre las cejas',
        'Intenta elevar las cejas mientras aplicas resistencia leve con los dedos',
        'Mantén la posición 5 segundos',
        'Relaja y descansa 3 segundos',
        'Repite el ejercicio'
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Fortalece los músculos frontales para mejorar la elevación de las cejas',
    ),
    Exercise(
      id: 'frontal_02',
      name: 'Fruncir el Ceño',
      targetRegion: FacialRegion.frontal,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 20),
      repetitions: 8,
      instructions: [
        'Intenta juntar las cejas hacia el centro',
        'Frunce el ceño como si estuvieras molesto',
        'Mantén 5 segundos',
        'Relaja completamente',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III],
      description: 'Activa los músculos corrugadores de la frente',
    ),

    // EJERCICIOS DE REGIÓN OCULAR
    Exercise(
      id: 'ocular_01',
      name: 'Cierre Palpebral Suave',
      targetRegion: FacialRegion.ocular,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 30),
      repetitions: 10,
      instructions: [
        'Cierra los ojos lentamente contando hasta 5',
        'Aprieta suavemente los párpados',
        'Mantén cerrados 3 segundos',
        'Abre lentamente',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Mejora el cierre palpebral y previene el ojo seco',
    ),
    Exercise(
      id: 'ocular_02',
      name: 'Parpadeo Rápido',
      targetRegion: FacialRegion.ocular,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 20),
      repetitions: 15,
      instructions: [
        'Parpadea rápidamente 10 veces seguidas',
        'Descansa 3 segundos con ojos cerrados',
        'Repite la secuencia',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III],
      description: 'Fortalece el músculo orbicular del ojo',
    ),
    Exercise(
      id: 'ocular_03',
      name: 'Guiño Alternado',
      targetRegion: FacialRegion.ocular,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 30),
      repetitions: 12,
      instructions: [
        'Guiña el ojo del lado afectado',
        'Mantén 3 segundos',
        'Abre y descansa',
        'Alterna con el ojo sano',
      ],
      requiredGrade: [HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Trabaja la coordinación y fuerza de cada ojo por separado',
    ),

    // EJERCICIOS DE MEJILLA (buccinador)
    Exercise(
      id: 'cheek_01',
      name: 'Inflar Mejillas',
      targetRegion: FacialRegion.cheek,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 30),
      repetitions: 8,
      instructions: [
        'Inhala aire por la nariz',
        'Infla ambas mejillas al máximo',
        'Retén el aire 10 segundos',
        'Exhala lentamente por la boca',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Fortalece el músculo buccinador de las mejillas',
    ),
    Exercise(
      id: 'cheek_02',
      name: 'Masaje Circular de Mejilla',
      targetRegion: FacialRegion.cheek,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 40),
      repetitions: 6,
      instructions: [
        'Coloca los dedos en las mejillas',
        'Realiza movimientos circulares suaves',
        'Masajea de adentro hacia afuera',
        'Aplica presión moderada',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV, HouseBrackmannGrade.V],
      description: 'Estimula la circulación y relaja los músculos faciales',
    ),
    Exercise(
      id: 'cheek_03',
      name: 'Sonrisa Asimétrica',
      targetRegion: FacialRegion.cheek,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 25),
      repetitions: 10,
      instructions: [
        'Intenta sonreír solo del lado afectado',
        'Usa el dedo para ayudar a elevar la comisura',
        'Mantén 5 segundos',
        'Relaja lentamente',
      ],
      requiredGrade: [HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Trabaja específicamente el lado afectado para mejorar la simetría',
    ),

    // EJERCICIOS DE BOCA/LABIOS
    Exercise(
      id: 'mouth_01',
      name: 'Beso con Resistencia',
      targetRegion: FacialRegion.mouth,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 30),
      repetitions: 10,
      instructions: [
        'Forma una "O" con los labios como si fueras a dar un beso',
        'Proyecta los labios hacia adelante',
        'Mantén la posición 5 segundos',
        'Relaja y repite',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Fortalece el músculo orbicular de los labios',
    ),
    Exercise(
      id: 'mouth_02',
      name: 'Sonrisa Amplia',
      targetRegion: FacialRegion.mouth,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 25),
      repetitions: 12,
      instructions: [
        'Sonríe mostrando todos los dientes',
        'Intenta elevar ambas comisuras por igual',
        'Mantén 5 segundos',
        'Relaja completamente',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III],
      description: 'Mejora la simetría de la sonrisa y fortalece músculos faciales',
    ),
    Exercise(
      id: 'mouth_03',
      name: 'Ejercicio del Silbido',
      targetRegion: FacialRegion.mouth,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 30),
      repetitions: 8,
      instructions: [
        'Intenta formar la posición de silbar',
        'No es necesario que salga sonido',
        'Mantén la posición 5 segundos',
        'Relaja y repite',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III],
      description: 'Fortalece el control fino de los labios',
    ),
    Exercise(
      id: 'mouth_04',
      name: 'Movimiento de Labios en "E-U"',
      targetRegion: FacialRegion.mouth,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 30),
      repetitions: 10,
      instructions: [
        'Di "EEEEE" estirando los labios hacia los lados',
        'Luego di "UUUUU" proyectando los labios hacia adelante',
        'Alterna entre ambas posiciones',
        'Mantén cada posición 3 segundos',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Mejora la movilidad y coordinación de los labios',
    ),

    // EJERCICIOS DE CARA COMPLETA
    Exercise(
      id: 'full_01',
      name: 'Masaje Facial Completo',
      targetRegion: FacialRegion.full,
      difficulty: Difficulty.beginner,
      duration: const Duration(minutes: 1),
      repetitions: 1,
      instructions: [
        'Masajea suavemente toda la cara con movimientos circulares',
        'Comienza por la frente',
        'Continúa con las mejillas',
        'Termina en la mandíbula',
        'Usa presión suave y constante',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV, HouseBrackmannGrade.V],
      description: 'Relaja y estimula todos los músculos faciales',
    ),
    Exercise(
      id: 'full_02',
      name: 'Expresiones Faciales',
      targetRegion: FacialRegion.full,
      difficulty: Difficulty.intermediate,
      duration: const Duration(seconds: 45),
      repetitions: 6,
      instructions: [
        'Haz diferentes expresiones: sorpresa, alegría, tristeza',
        'Mantén cada expresión 5 segundos',
        'Intenta exagerar los movimientos',
        'Relaja entre cada expresión',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III],
      description: 'Trabaja múltiples grupos musculares faciales simultáneamente',
    ),
    Exercise(
      id: 'full_03',
      name: 'Pronunciación de Vocales',
      targetRegion: FacialRegion.full,
      difficulty: Difficulty.beginner,
      duration: const Duration(seconds: 40),
      repetitions: 8,
      instructions: [
        'Pronuncia lentamente: A-E-I-O-U',
        'Exagera el movimiento de la boca',
        'Mantén cada vocal 3 segundos',
        'Observa tu simetría en un espejo',
      ],
      requiredGrade: [HouseBrackmannGrade.II, HouseBrackmannGrade.III, HouseBrackmannGrade.IV],
      description: 'Mejora la articulación y coordinación facial global',
    ),
  ];

  List<Exercise> getAllExercises() => _exercises;

  List<Exercise> getExercisesByRegion(FacialRegion region) {
    return _exercises.where((e) => e.targetRegion == region).toList();
  }

  List<Exercise> getExercisesByGrade(HouseBrackmannGrade grade) {
    return _exercises.where((e) => e.requiredGrade.contains(grade)).toList();
  }

  List<Exercise> getExercisesByDifficulty(Difficulty difficulty) {
    return _exercises.where((e) => e.difficulty == difficulty).toList();
  }

  // Motor de recomendación inteligente
  List<Exercise> recommendExercises(FacialAnalysisResult analysis) {
    final exercises = <Exercise>[];
    final metrics = analysis.metrics;

    // Priorizar región más afectada (boca)
    if (metrics['mouth_asymmetry']! > 0.3) {
      exercises.addAll(
        getExercisesByRegion(FacialRegion.mouth)
            .where((e) => e.difficulty == Difficulty.beginner || e.difficulty == Difficulty.intermediate)
            .take(2),
      );
    }

    // Región ocular si hay déficit
    if (metrics['eye_closure_deficit']! > 0.2) {
      exercises.addAll(
        getExercisesByRegion(FacialRegion.ocular)
            .where((e) => e.requiredGrade.contains(analysis.grade))
            .take(2),
      );
    }

    // Región frontal si hay asimetría de cejas
    if (metrics['eyebrow_asymmetry']! > 0.25) {
      exercises.add(
        getExercisesByRegion(FacialRegion.frontal)
            .firstWhere(
              (e) => e.id == 'frontal_01',
              orElse: () => getExercisesByRegion(FacialRegion.frontal).first,
            ),
      );
    }

    // Siempre incluir un ejercicio de mejilla
    final cheekExercise = getExercisesByRegion(FacialRegion.cheek)
        .firstWhere(
          (e) => e.requiredGrade.contains(analysis.grade),
          orElse: () => getExercisesByRegion(FacialRegion.cheek).first,
        );
    if (!exercises.contains(cheekExercise)) {
      exercises.add(cheekExercise);
    }

    // Completar hasta 6 ejercicios con ejercicios de cara completa o según el grado
    while (exercises.length < 6) {
      final remainingExercises = getExercisesByGrade(analysis.grade)
          .where((e) => !exercises.contains(e))
          .toList();

      if (remainingExercises.isEmpty) break;

      // Preferir ejercicios de cara completa si están disponibles
      final fullFaceExercise = remainingExercises.firstWhere(
        (e) => e.targetRegion == FacialRegion.full,
        orElse: () => remainingExercises.first,
      );

      exercises.add(fullFaceExercise);
    }

    return exercises.take(6).toList();
  }

  Exercise? getExerciseById(String id) {
    try {
      return _exercises.firstWhere((e) => e.id == id);
    } catch (e) {
      return null;
    }
  }
}

