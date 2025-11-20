import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:sonrie_app/screens/auth/login_screen.dart';
import 'package:sonrie_app/screens/auth/register_screen.dart';
import 'package:sonrie_app/screens/auth/reset_password_screen.dart';
import 'package:sonrie_app/screens/consent/consent_screen_v2.dart' as consent;
import 'package:sonrie_app/screens/history/history_choice_screen.dart';
import 'package:sonrie_app/screens/history/history_form_screen.dart';
import 'package:sonrie_app/screens/scan/scan_screen_v2.dart';
import 'package:sonrie_app/screens/scan/scan_screen_web.dart';
import 'package:sonrie_app/screens/scan/diagnosis_result_screen.dart';
import 'package:sonrie_app/screens/home/home_screen.dart';
import 'package:sonrie_app/screens/calendar/calendar_screen.dart';
import 'package:sonrie_app/screens/rehab/exercise_plan_screen.dart';
import 'package:sonrie_app/screens/rehab/exercise_session_screen.dart';
import 'package:sonrie_app/screens/dataset/dataset_manager_screen.dart';
import 'package:sonrie_app/screens/dataset/dataset_training_screen.dart';
import 'package:sonrie_app/models/exercise.dart';
import 'package:sonrie_app/models/facial_analysis_result.dart';

Widget _placeholder(String title) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: Center(child: Text('Pantalla $title')),
);

GoRouter buildRouter() => GoRouter(
  initialLocation: '/login',
  routes: [
    // Autenticación
    GoRoute(path: '/login', builder: (c, s) => const LoginScreen()),
    GoRoute(path: '/reset-password', builder: (c, s) => const ResetPasswordScreen()),
    GoRoute(path: '/register', builder: (c, s) => const RegisterScreen()),

    // Onboarding
    GoRoute(path: '/consent', builder: (c, s) => const consent.ConsentScreenV2()),
    GoRoute(path: '/history-choice', builder: (c, s) => const HistoryChoiceScreen()),
    GoRoute(path: '/history', builder: (c, s) => const HistoryFormScreen()),

    // Diagnóstico
    GoRoute(
      path: '/scan',
      builder: (c, s) => kIsWeb ? const ScanScreenWeb() : const ScanScreenV2(),
    ),
    GoRoute(
      path: '/diagnosis-result',
      builder: (c, s) {
        final data = s.extra as Map<String, dynamic>;
        final result = data['result'] as FacialAnalysisResult;
        final photoPath = data['photoPath'] as String?;
        final imageDataUrl = data['imageDataUrl'] as String?;
        return DiagnosisResultScreen(
          result: result,
          photoPath: photoPath,
          imageDataUrl: imageDataUrl,
        );
      },
    ),

    // Gestión de Dataset (solo web)
    GoRoute(
      path: '/dataset-manager',
      builder: (c, s) => const DatasetManagerScreen(),
    ),

    GoRoute(
      path: '/dataset-training',
      builder: (c, s) => const DatasetTrainingScreen(),
    ),

    // Rehabilitación
    GoRoute(
      path: '/rehab/plan',
      builder: (c, s) {
        final diagnosis = s.extra as FacialAnalysisResult?;
        return ExercisePlanScreen(diagnosis: diagnosis);
      },
    ),
    GoRoute(
      path: '/rehab/session',
      builder: (c, s) {
        final exercise = s.extra as Exercise;
        return ExerciseSessionScreen(exercise: exercise);
      },
    ),

    // Navegación principal
    GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
    GoRoute(path: '/calendar', builder: (c, s) => const CalendarScreen()),
    GoRoute(path: '/reminders', builder: (c, s) => _placeholder('Recordatorios')),
  ],
);
