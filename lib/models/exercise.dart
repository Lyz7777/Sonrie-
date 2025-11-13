import 'house_brackmann_grade.dart';

enum FacialRegion { frontal, ocular, cheek, mouth, full }

enum Difficulty { beginner, intermediate, advanced }

class Exercise {
  final String id;
  final String name;
  final FacialRegion targetRegion;
  final Difficulty difficulty;
  final Duration duration;
  final int repetitions;
  final List<String> instructions;
  final String? videoAsset;
  final List<HouseBrackmannGrade> requiredGrade;
  final String description;

  Exercise({
    required this.id,
    required this.name,
    required this.targetRegion,
    required this.difficulty,
    required this.duration,
    required this.repetitions,
    required this.instructions,
    this.videoAsset,
    required this.requiredGrade,
    required this.description,
  });

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'target_region': targetRegion.name,
      'difficulty': difficulty.name,
      'duration_seconds': duration.inSeconds,
      'repetitions': repetitions,
      'instructions': instructions,
      'video_asset': videoAsset,
      'required_grade': requiredGrade.map((g) => g.index + 1).toList(),
      'description': description,
    };
  }
}

class ExerciseMetrics {
  final bool isCorrect;
  final double amplitude; // 0.0-1.0
  final String feedback;
  final Map<String, dynamic>? landmarks;

  ExerciseMetrics({
    required this.isCorrect,
    required this.amplitude,
    required this.feedback,
    this.landmarks,
  });
}

