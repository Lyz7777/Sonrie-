import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'router/app_router.dart';
import 'screens/services/supabase_service.dart';


void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await SupabaseService().init(); // <-- importante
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