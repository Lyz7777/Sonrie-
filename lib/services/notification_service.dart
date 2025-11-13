import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:timezone/timezone.dart' as tz;

class NotificationService {
  static final NotificationService _instance = NotificationService._();
  NotificationService._();
  factory NotificationService() => _instance;

  final FlutterLocalNotificationsPlugin _notifications =
      FlutterLocalNotificationsPlugin();

  bool _initialized = false;

  Future<void> init() async {
    if (_initialized) return;

    const androidSettings = AndroidInitializationSettings('@mipmap/ic_launcher');
    const iosSettings = DarwinInitializationSettings(
      requestAlertPermission: true,
      requestBadgePermission: true,
      requestSoundPermission: true,
    );

    const settings = InitializationSettings(
      android: androidSettings,
      iOS: iosSettings,
    );

    await _notifications.initialize(
      settings,
      onDidReceiveNotificationResponse: _onNotificationTap,
    );

    // Solicitar permisos en Android 13+
    await _notifications
        .resolvePlatformSpecificImplementation<
            AndroidFlutterLocalNotificationsPlugin>()
        ?.requestNotificationsPermission();

    _initialized = true;
  }

  Future<void> scheduleExerciseReminder({
    required DateTime scheduledDate,
    required String exerciseName,
  }) async {
    await init();

    final id = scheduledDate.millisecondsSinceEpoch ~/ 1000;

    await _notifications.zonedSchedule(
      id,
      '🏋️ Hora de ejercitar',
      'No olvides hacer: $exerciseName',
      tz.TZDateTime.from(scheduledDate, tz.local),
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'exercise_reminders',
          'Recordatorios de Ejercicios',
          channelDescription: 'Notificaciones para tus sesiones de rehabilitación',
          importance: Importance.high,
          priority: Priority.high,
          icon: '@mipmap/ic_launcher',
        ),
        iOS: DarwinNotificationDetails(
          presentAlert: true,
          presentBadge: true,
          presentSound: true,
        ),
      ),
      androidScheduleMode: AndroidScheduleMode.exactAllowWhileIdle,
      uiLocalNotificationDateInterpretation:
          UILocalNotificationDateInterpretation.absoluteTime,
      matchDateTimeComponents: DateTimeComponents.time,
    );
  }

  Future<void> scheduleWeeklyReminders({
    required List<DateTime> scheduledDates,
  }) async {
    // Cancelar notificaciones previas
    await cancelAllReminders();

    // Programar nuevas notificaciones
    for (final date in scheduledDates) {
      await scheduleExerciseReminder(
        scheduledDate: date,
        exerciseName: 'Sesión de rehabilitación',
      );
    }
  }

  Future<void> cancelAllReminders() async {
    await _notifications.cancelAll();
  }

  Future<void> cancelReminder(int id) async {
    await _notifications.cancel(id);
  }

  void _onNotificationTap(NotificationResponse response) {
    // TODO: Implementar navegación a pantalla de ejercicios
    print('Notificación tocada: ${response.payload}');
  }

  Future<void> showImmediateNotification({
    required String title,
    required String body,
  }) async {
    await init();

    await _notifications.show(
      DateTime.now().millisecondsSinceEpoch % 100000,
      title,
      body,
      const NotificationDetails(
        android: AndroidNotificationDetails(
          'general',
          'General',
          channelDescription: 'Notificaciones generales',
          importance: Importance.high,
          priority: Priority.high,
        ),
        iOS: DarwinNotificationDetails(),
      ),
    );
  }
}

