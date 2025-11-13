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
      backgroundColor: const Color(0xFFFFF4E6), // Naranja muy clarito
      body: SafeArea(
        child: Column(
          children: [
            // Header con fondo naranja
            Container(
              padding: const EdgeInsets.all(20),
              decoration: const BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Color(0xFFFFB347), // Naranja claro
                    Color(0xFFFF9A56), // Naranja medio
                  ],
                  begin: Alignment.topLeft,
                  end: Alignment.bottomRight,
                ),
                boxShadow: [
                  BoxShadow(
                    color: Color(0xFFFF9A56),
                    blurRadius: 10,
                    offset: Offset(0, 2),
                  ),
                ],
              ),
              child: Row(
                children: [
                  // Botón de regresar
                  IconButton(
                    icon: const Icon(Icons.arrow_back, color: Colors.white),
                    onPressed: () => Navigator.of(context).pop(),
                    tooltip: 'Regresar',
                  ),
                  const SizedBox(width: 8),
                  const Expanded(
                    child: Text(
                      'Consentimiento informado',
                      style: TextStyle(
                        fontSize: 22,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // ...existing code...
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
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'CONSENTIMIENTO INFORMADO',
                            style: TextStyle(
                              fontSize: 18,
                              fontWeight: FontWeight.bold,
                              color: Colors.grey[800],
                            ),
                          ),
                          const SizedBox(height: 16),
                          Text(
                            'Declaro que he sido informado(a) de lo siguiente:',
                            style: TextStyle(
                              fontSize: 15,
                              fontWeight: FontWeight.w600,
                              color: Colors.grey[700],
                              height: 1.6,
                            ),
                          ),
                          const SizedBox(height: 16),
                          _buildConsentSection(
                            '1. Objetivo del estudio',
                            'El propósito de esta investigación es desarrollar una aplicación móvil para apoyar la rehabilitación física y emocional de pacientes con parálisis facial. La aplicación incluirá rutinas de ejercicios, recordatorios, retroalimentación, seguimiento de evolución y recursos de apoyo psicológico.',
                          ),
                          _buildConsentSection(
                            '2. Participación voluntaria',
                            'Mi participación (o la de la persona bajo mi responsabilidad) en este estudio es completamente voluntaria. Puedo retirarme en cualquier momento sin que esto afecte mi atención médica o cualquier otro aspecto relacionado con mi salud.',
                          ),
                          _buildConsentSection(
                            '3. Beneficios y compensación',
                            'No recibiré compensación económica por mi participación, aunque se espera que los resultados beneficien a personas con condiciones similares a la mía.',
                          ),
                          _buildConsentSection(
                            '4. Confidencialidad',
                            'La información obtenida será tratada de manera confidencial y se almacenará en medios electrónicos y/o físicos bajo custodia de la Fundación Universitaria María Cano. Solo los investigadores tendrán acceso a los datos.',
                          ),
                          _buildConsentSection(
                            '5. Anonimato',
                            'Los resultados de la investigación se manejarán de forma anónima. Mi identidad no será revelada a terceros (empleadores, instituciones educativas, médicos, etc.).',
                          ),
                          _buildConsentSection(
                            '6. Uso de datos',
                            'Autorizo el uso de los datos personales, fotografías, videos u otra información recopilada durante el estudio con fines académicos o científicos, como presentaciones en seminarios, congresos o publicaciones.',
                          ),
                          const SizedBox(height: 16),
                          Container(
                            padding: const EdgeInsets.all(12),
                            decoration: BoxDecoration(
                              color: const Color(0xFFFF9A56).withOpacity(0.1),
                              borderRadius: BorderRadius.circular(8),
                              border: Border.all(
                                color: const Color(0xFFFF9A56).withOpacity(0.3),
                              ),
                            ),
                            child: Text(
                              'Confirmo que:\n'
                              '• He leído y comprendido la información contenida en este documento.\n'
                              '• He sido informado(a) de manera clara sobre el estudio, sus objetivos, procedimientos y posibles riesgos.\n'
                              '• Entiendo que esta aplicación no ofrece un diagnóstico médico y que puedo revocar mi consentimiento en cualquier momento.',
                              style: TextStyle(
                                fontSize: 13,
                                height: 1.5,
                                color: Colors.grey[800],
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),

                    const SizedBox(height: 24),

                    // Checkbox 1
                    _buildCheckboxOption(
                      value: _accepts,
                      label: 'Acepto el consentimiento informado y autorizo el tratamiento de mis datos',
                      onChanged: (v) => setState(() => _accepts = v ?? false),
                    ),

                    const SizedBox(height: 16),

                    // Checkbox 2
                    _buildCheckboxOption(
                      value: _allowImages,
                      label: 'Autorizo el uso de fotografías y videos con fines académicos o científicos',
                      onChanged: (v) => setState(() => _allowImages = v ?? false),
                    ),

                    const SizedBox(height: 20),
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
      await supa.from('consentimientos').upsert(
        {
          'user_id': uid,
          'acepta': true,
          'permite_imagenes': _allowImages,
        },
        onConflict: 'user_id', // Especificar el campo único para resolver conflictos
      );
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

  Widget _buildConsentSection(String title, String content) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: TextStyle(
              fontSize: 14,
              fontWeight: FontWeight.w700,
              color: const Color(0xFFFF6B35),
              height: 1.4,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            content,
            style: TextStyle(
              fontSize: 14,
              height: 1.6,
              color: Colors.grey[700],
            ),
          ),
        ],
      ),
    );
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
