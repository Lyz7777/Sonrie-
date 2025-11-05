import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sonrie_app/screens/services/supabase_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';

class HistoryChoiceScreen extends StatefulWidget {
  const HistoryChoiceScreen({super.key}); // <- constructor const
  @override
  State<HistoryChoiceScreen> createState() => _HistoryChoiceScreenState();
}

class _HistoryChoiceScreenState extends State<HistoryChoiceScreen> {
  bool _busy = false;
  Map<String, dynamic>? _latest;

  @override
  void initState() {
    super.initState();
    debugPrint('>>> HistoryChoiceScreen cargó'); // para confirmar
  }

  Future<void> _loadLatest() async {
    setState(() => _busy = true);
    try {
      final supa = SupabaseService().client;
      final uid = supa.auth.currentUser?.id;
      if (uid == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Necesitas iniciar sesión.')),
        );
        return;
      }

      try {
        final data = await supa
            .from('historias_clinicas')
            .select('id, created_at, updated_at')
            .eq('user_id', uid)
            .order('created_at', ascending: false)
            .limit(1)
            .maybeSingle();
        _latest = data;
      } on PostgrestException catch (e) {
        if (e.code == '42703') {
          try {
            final data = await supa
                .from('historias_clinicas')
                .select('id, updated_at')
                .eq('user_id', uid)
                .order('updated_at', ascending: false)
                .limit(1)
                .maybeSingle();
            _latest = data;
          } catch (_) {
            _latest = null;
          }
        } else {
          rethrow;
        }
      }

      if (_latest == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content:
                Text('No encontramos una historia reciente. Crea una nueva.'),
          ),
        );
      } else {
        final id = _latest!['id'];
        showDialog(
          context: context,
          builder: (_) => AlertDialog(
            title: const Text('Historia encontrada'),
            content: Text('Usaremos tu historia más reciente (ID: $id).'),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text('OK')),
            ],
          ),
        );
      }
    } catch (e) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [Color(0xFFE9D8FD), Color(0xFFD6BCFA), Color(0xFFC4B5FD)],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: ConstrainedBox(
                constraints: const BoxConstraints(maxWidth: 480),
                child: Column(
                  children: [
                    const SizedBox(height: 8),
                    Icon(Icons.health_and_safety_rounded,
                        size: 84, color: Colors.white.withOpacity(0.95)),
                    const SizedBox(height: 16),
                    const Text(
                      'Historia Clínica',
                      textAlign: TextAlign.center,
                      style: TextStyle(
                        fontSize: 34,
                        fontWeight: FontWeight.w800,
                        color: Colors.white,
                        shadows: [
                          Shadow(
                              color: Colors.black26,
                              blurRadius: 12,
                              offset: Offset(0, 4))
                        ],
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '¿Qué deseas hacer ahora?',
                      style: TextStyle(
                        color: Colors.white.withOpacity(0.95),
                        fontSize: 16,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                    const SizedBox(height: 28),
                    _ChoiceCard(
                      icon: Icons.add_circle_outline_rounded,
                      title: 'Crear nueva historia',
                      subtitle:
                          'Comienza una nueva ficha para tu rehabilitación.',
                      primary: true,
                      onTap: _busy ? null : () => context.go('/history'),
                    ),
                    const SizedBox(height: 16),
                    _ChoiceCard(
                      icon: Icons.history_rounded,
                      title: 'Usar la más reciente',
                      subtitle:
                          'Continuar con tu última historia guardada (si existe).',
                      onTap: _busy ? null : _loadLatest,
                    ),
                    const SizedBox(height: 24),
                    if (_busy)
                      const Padding(
                        padding: EdgeInsets.only(top: 8),
                        child: CircularProgressIndicator(),
                      ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class _ChoiceCard extends StatelessWidget {
  final IconData icon;
  final String title;
  final String subtitle;
  final bool primary;
  final VoidCallback? onTap;

  const _ChoiceCard({
    required this.icon,
    required this.title,
    required this.subtitle,
    this.primary = false,
    this.onTap,
  });

  @override
  Widget build(BuildContext context) {
    final bg = primary ? const Color(0xFFB794F4) : Colors.white;
    final fg = primary ? Colors.white : const Color(0xFF553C9A);

    return AnimatedContainer(
      duration: const Duration(milliseconds: 220),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(20),
        boxShadow: [
          BoxShadow(
              color: Colors.black.withOpacity(0.15),
              blurRadius: 24,
              offset: Offset(0, 10))
        ],
      ),
      child: Material(
        color: Colors.transparent,
        borderRadius: BorderRadius.circular(20),
        child: InkWell(
          borderRadius: BorderRadius.circular(20),
          onTap: onTap,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 18),
            child: Row(
              children: [
                Container(
                  width: 54,
                  height: 54,
                  decoration: BoxDecoration(
                    color: primary
                        ? Colors.white.withOpacity(0.22)
                        : const Color(0xFFEDE9FE),
                    borderRadius: BorderRadius.circular(14),
                  ),
                  child: Icon(icon, size: 30, color: fg),
                ),
                const SizedBox(width: 14),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(title,
                          style: TextStyle(
                              color: fg,
                              fontSize: 18,
                              fontWeight: FontWeight.w800)),
                      const SizedBox(height: 6),
                      Text(subtitle,
                          style: TextStyle(
                              color: fg.withOpacity(0.9), fontSize: 13.5)),
                    ],
                  ),
                ),
                const Icon(Icons.chevron_right_rounded, color: Colors.black38),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
