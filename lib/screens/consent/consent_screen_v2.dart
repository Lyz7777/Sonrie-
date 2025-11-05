import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sonrie_app/screens/services/supabase_service.dart';

class ConsentScreenV2 extends StatefulWidget {
  const ConsentScreenV2({super.key});
  @override
  State<ConsentScreenV2> createState() => _ConsentScreenV2State();
}

class _ConsentScreenV2State extends State<ConsentScreenV2> {
  bool _accepts = false;
  bool _allowImages = false;

  @override
  void initState() {
    super.initState();
    debugPrint('>>> CONSENT V2 CARGÓ');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: Colors.grey[50],
      body: SafeArea(
        child: Column(
          children: [
            // Header
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  Text(
                    'Consentimiento informado',
                    style: TextStyle(
                      fontSize: 22,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    ),
                  ),
                ],
              ),
            ),

            // Contenido con scroll
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(20),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    // Card con el texto del consentimiento
                    Container(
                      padding: const EdgeInsets.all(20),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withOpacity(0.05),
                            blurRadius: 10,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: Text(
                        'Autorizo el tratamiento de mis datos personales y biométricos '
                        'para la evaluación de asimetría facial, recomendaciones de ejercicios '
                        'y seguimiento clínico. Entiendo que esta app no ofrece un diagnóstico médico '
                        'y que puedo revocar mi consentimiento en cualquier momento.',
                        style: TextStyle(
                          fontSize: 15,
                          height: 1.6,
                          color: Colors.grey[700],
                        ),
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Checkbox 1
                    _buildCheckboxOption(
                      value: _accepts,
                      label: 'Acepto el consentimiento',
                      onChanged: (v) => setState(() => _accepts = v ?? false),
                    ),

                    const SizedBox(height: 16),

                    // Checkbox 2
                    _buildCheckboxOption(
                      value: _allowImages,
                      label: 'Autorizo guardar imágenes (opcional)',
                      onChanged: (v) => setState(() => _allowImages = v ?? false),
                    ),
                  ],
                ),
              ),
            ),

            // Botón Continuar
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: Colors.white,
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withOpacity(0.05),
                    blurRadius: 10,
                    offset: const Offset(0, -2),
                  ),
                ],
              ),
              child: SafeArea(
                top: false,
                child: SizedBox(
                  width: double.infinity,
                  height: 56,
                  child: ElevatedButton(
                    onPressed: _accepts ? _onContinue : null,
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFFFF9A56),
                      disabledBackgroundColor: Colors.grey[300],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                      elevation: _accepts ? 4 : 0,
                      shadowColor: const Color(0xFFFF6B35).withOpacity(0.3),
                    ),
                    child: Text(
                      'Continuar',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        color: _accepts ? Colors.white : Colors.grey[500],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _onContinue() async {
    final supa = SupabaseService().client;
    final uid = supa.auth.currentUser?.id;

    if (uid == null) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Inicia sesión primero')),
      );
      return;
    }

    try {
      await supa.from('consentimientos').upsert({
        'user_id': uid,
        'acepta': true,
        'permite_imagenes': _allowImages,
      });
    } catch (e) {
      debugPrint('⚠️ No se pudo guardar consentimiento: $e');
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('No se pudo guardar: $e')),
      );
    }

    if (!mounted) return;
    context.go('/history-choice');
  }

  Widget _buildCheckboxOption({
    required bool value,
    required String label,
    required ValueChanged<bool?> onChanged,
  }) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(12),
        border: Border.all(
          color: value ? const Color(0xFFFF9A56) : Colors.grey[300]!,
          width: value ? 2 : 1,
        ),
        boxShadow: [
          if (value)
            BoxShadow(
              color: const Color(0xFFFF9A56).withOpacity(0.1),
              blurRadius: 8,
              offset: const Offset(0, 2),
            ),
        ],
      ),
      child: Row(
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: const Color(0xFFFF9A56),
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(4),
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              label,
              style: TextStyle(
                fontSize: 16,
                fontWeight: value ? FontWeight.w600 : FontWeight.normal,
                color: Colors.grey[800],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
