import 'exercise.dart';

class ScheduledSession {
  final String id;
  final DateTime date;
  final String time;
  final List<Exercise> exercises;
  final String? notificationId;
  final SessionStatus status;

  ScheduledSession({
    required this.id,
    required this.date,
    required this.time,
    required this.exercises,
    this.notificationId,
    this.status = SessionStatus.pending,
  });
}

enum SessionStatus { pending, completed, skipped }

