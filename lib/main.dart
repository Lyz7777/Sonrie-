// dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:timezone/data/latest.dart' as tz;
import 'router/app_router.dart';
import 'screens/services/supabase_service.dart';
import 'services/notification_service.dart';
import 'services/facial_analyzer_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  try {
    // Configurar timezone para notificaciones
    tz.initializeTimeZones();

    // Inicializar servicios
    await SupabaseService().init();
    await NotificationService().init();
    await FacialAnalyzerService().init();
  } catch (e, stackTrace) {
    debugPrint('Error durante la inicialización: $e');
    debugPrint('StackTrace: $stackTrace');
  }

  runApp(const ProviderScope(child: SonrieApp()));
}

class SonrieApp extends StatelessWidget {
  const SonrieApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Sonríe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50)),
        useMaterial3: true,
      ),
      routerConfig: buildRouter(),
    );
  }
}