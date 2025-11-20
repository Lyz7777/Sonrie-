// dart
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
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

class SonrieApp extends StatefulWidget {
  const SonrieApp({super.key});

  @override
  State<SonrieApp> createState() => _SonrieAppState();
}

class _SonrieAppState extends State<SonrieApp> {
  final _router = buildRouter();

  @override
  void initState() {
    super.initState();
    _setupAuthListener();
  }

  void _setupAuthListener() {
    // Escuchar cambios en el estado de autenticación
    SupabaseService().client.auth.onAuthStateChange.listen((data) {
      final event = data.event;
      final session = data.session;

      debugPrint('🔐 Auth event: $event');
      debugPrint('📧 Session user: ${session?.user?.email}');

      // Si el evento es PASSWORD_RECOVERY, redirigir a la pantalla de reset
      if (event == AuthChangeEvent.passwordRecovery) {
        debugPrint('🔑 Detectado evento de recuperación de contraseña');

        if (session != null) {
          debugPrint('✅ Sesión válida, redirigiendo...');
          // Navegar a la pantalla de reset
          Future.delayed(const Duration(milliseconds: 500), () {
            _router.go('/reset-password');
          });
        } else {
          debugPrint('❌ No hay sesión válida para recuperación');
        }
      }

      // También escuchar cuando se completa el sign-in con el token
      if (event == AuthChangeEvent.signedIn && session != null) {
        // Verificar si es un recovery token mirando la URL
        final currentPath = _router.routerDelegate.currentConfiguration.uri.toString();
        if (currentPath.contains('type=recovery') || currentPath.contains('reset')) {
          debugPrint('🔄 Token de recuperación procesado, redirigiendo...');
          Future.delayed(const Duration(milliseconds: 300), () {
            _router.go('/reset-password');
          });
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp.router(
      title: 'Sonríe',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        colorScheme: ColorScheme.fromSeed(seedColor: const Color(0xFF4CAF50)),
        useMaterial3: true,
      ),
      routerConfig: _router,
    );
  }
}