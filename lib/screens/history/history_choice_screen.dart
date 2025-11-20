import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sonrie_app/screens/services/supabase_service.dart';
import 'package:sonrie_app/screens/services/app_header.dart';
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
        if (!mounted) return;
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Necesitas iniciar sesión.')),
        );
        return;
      }

      try {
        // Cargar TODOS los datos de la historia clínica
        final data = await supa
            .from('historias_clinicas')
            .select('*')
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
                .select('*')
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

      if (!mounted) return;

      if (_latest == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('No encontramos una historia reciente. Crea una nueva.'),
          ),
        );
      } else {
        // Verificar que realmente tenga datos válidos
        final hasValidData = _latest!['nombre'] != null &&
                             _latest!['apellido'] != null &&
                             _latest!['nombre'].toString().isNotEmpty;

        if (!hasValidData) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('La historia encontrada no tiene datos válidos. Por favor, crea una nueva.'),
              duration: Duration(seconds: 4),
            ),
          );
        } else {
          // Mostrar resumen completo y redirigir automáticamente
          await _showHistorySummaryAndContinue();
        }
      }
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error: $e')),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _showHistorySummaryAndContinue() async {
    if (_latest == null) return;

    await showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => AlertDialog(
        title: Row(
          children: [
            const Icon(Icons.medical_information, color: Color(0xFF9B8BC4)),
            const SizedBox(width: 8),
            const Text('Historia Clínica Encontrada'),
          ],
        ),
        content: SingleChildScrollView(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                '📋 Resumen de tu Historia Clínica:',
                style: TextStyle(
                  fontWeight: FontWeight.bold,
                  fontSize: 16,
                  color: Color(0xFF7B68A8),
                ),
              ),
              const SizedBox(height: 12),
              _buildSummaryRow('👤 Nombre', '${_latest!['nombre'] ?? ''} ${_latest!['apellido'] ?? ''}'),
              _buildSummaryRow('📞 Teléfono', _latest!['telefono']?.toString() ?? 'No especificado'),
              _buildSummaryRow('💼 Ocupación', _latest!['ocupacion']?.toString() ?? 'No especificado'),
              _buildSummaryRow('⚧ Sexo', _latest!['sexo']?.toString() ?? 'No especificado'),
              _buildSummaryRow('🎂 Edad', _latest!['edad']?.toString() ?? 'No especificado'),
              _buildSummaryRow('😖 Escala de dolor', '${_latest!['escala_dolor']?.toString() ?? '0'}/10'),
              if (_latest!['motivo_consulta'] != null && _latest!['motivo_consulta'].toString().isNotEmpty)
                Padding(
                  padding: const EdgeInsets.only(top: 8),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        '📝 Motivo de consulta:',
                        style: TextStyle(fontWeight: FontWeight.w600),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        _latest!['motivo_consulta'].toString(),
                        style: const TextStyle(fontSize: 13),
                      ),
                    ],
                  ),
                ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: const Color(0xFFE8DDF5).withOpacity(0.5),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: const Row(
                  children: [
                    Icon(Icons.info_outline, size: 20, color: Color(0xFF7B68A8)),
                    SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        'Usaremos esta información para continuar con tu análisis facial.',
                        style: TextStyle(fontSize: 12, color: Color(0xFF7B68A8)),
                      ),
                    ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(context);
              // No redirigir, quedarse aquí
            },
            child: const Text('Cancelar'),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(
              backgroundColor: const Color(0xFF9B8BC4),
              foregroundColor: Colors.white,
            ),
            onPressed: () {
              Navigator.pop(context);
              // Redirigir automáticamente a la cámara
              context.go('/scan');
            },
            child: const Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text('Continuar'),
                SizedBox(width: 8),
                Icon(Icons.camera_alt, size: 18),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildSummaryRow(String label, String value) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 120,
            child: Text(
              label,
              style: const TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: 13,
              ),
            ),
          ),
          Expanded(
            child: Text(
              value,
              style: const TextStyle(fontSize: 13),
            ),
          ),
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: const AppHeader(
        title: 'Historia Clínica',
        showBackButton: true,
        gradientColors: [
          Color(0xFFB8A8D9), // Morado claro
          Color(0xFF9B8BC4), // Morado medio
        ],
      ),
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
