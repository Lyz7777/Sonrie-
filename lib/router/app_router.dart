import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';

import 'package:sonrie_app/screens/auth/login_screen.dart';
import 'package:sonrie_app/screens/auth/register_screen.dart';
import 'package:sonrie_app/screens/consent/consent_screen_v2.dart' as consent;
import 'package:sonrie_app/screens/history/history_choice_screen.dart';
import 'package:sonrie_app/screens/history/history_form_screen.dart';
import 'package:sonrie_app/screens/scan/scan_screen_v2.dart';
import 'package:sonrie_app/screens/home/home_screen.dart';
import 'package:sonrie_app/screens/calendar/calendar_screen.dart';

Widget _placeholder(String title) => Scaffold(
  appBar: AppBar(title: Text(title)),
  body: Center(child: Text('Pantalla $title')),
);

GoRouter buildRouter() => GoRouter(
  initialLocation: '/login',
  routes: [
    GoRoute(path: '/login', builder: (c, s) => const LoginScreen()),
    GoRoute(path: '/register', builder: (c, s) => const RegisterScreen()),
    GoRoute(path: '/consent', builder: (c, s) => const consent.ConsentScreenV2()),
    GoRoute(path: '/history-choice', builder: (c, s) => const HistoryChoiceScreen()),
    GoRoute(path: '/history', builder: (c, s) => const HistoryFormScreen()),
    GoRoute(path: '/scan', builder: (c, s) => const ScanScreenV2()),
    GoRoute(path: '/home', builder: (c, s) => const HomeScreen()),
    GoRoute(path: '/calendar', builder: (c, s) => const CalendarScreen()),
    GoRoute(path: '/rehab', builder: (c, s) => _placeholder('Rehabilitación')),
    GoRoute(path: '/reminders', builder: (c, s) => _placeholder('Recordatorios')),
  ],
);
