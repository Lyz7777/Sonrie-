import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:sonrie_app/screens/services/supabase_service.dart';
import 'package:sonrie_app/screens/services/app_header.dart';

class HistoryFormScreen extends StatefulWidget {
  const HistoryFormScreen({super.key});

  @override
  State<HistoryFormScreen> createState() => _HistoryFormScreenState();
}

class _HistoryFormScreenState extends State<HistoryFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _nombre = TextEditingController();
  final _apellido = TextEditingController();
  final _telefono = TextEditingController();
  final _ocupacion = TextEditingController();
  final _edad = TextEditingController();
  final _motivo = TextEditingController();
  String? _sexo;
  int _dolor = 0;

  @override
  void dispose() {
    _nombre.dispose();
    _apellido.dispose();
    _telefono.dispose();
    _ocupacion.dispose();
    _edad.dispose();
    _motivo.dispose();
    super.dispose();
  }

  String? _req(String? v) => (v == null || v.isEmpty) ? 'Requerido' : null;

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
            colors: [
              Color(0xFFD4C5E8),
              Color(0xFFE8DDF5),
              Color(0xFFF5F0FF),
            ],
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
          ),
        ),
        child: SafeArea(
          child: Column(
            children: [
              Container(
                padding:
                    const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
                child: Column(
                  children: [
                    Container(
                      width: 70,
                      height: 70,
                      decoration: BoxDecoration(
                        color: Colors.white.withOpacity(0.9),
                        shape: BoxShape.circle,
                        boxShadow: [
                          BoxShadow(
                            color: const Color(0xFFB8A8D9).withOpacity(0.3),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),
                      child: const Icon(
                        Icons.medical_services_rounded,
                        color: Color(0xFFB8A8D9),
                        size: 35,
                      ),
                    ),
                    const SizedBox(height: 16),
                    const Text(
                      'Historia Clínica',
                      style: TextStyle(
                        fontSize: 28,
                        fontWeight: FontWeight.w700,
                        color: Color(0xFF7B68A8),
                        letterSpacing: 0.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'Completa tu información médica',
                      style: TextStyle(
                        fontSize: 15,
                        color: const Color(0xFF7B68A8).withOpacity(0.7),
                        fontWeight: FontWeight.w400,
                      ),
                    ),
                  ],
                ),
              ),
              Expanded(
                child: Form(
                  key: _formKey,
                  child: ListView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    children: [
                      const SizedBox(height: 8),
                      _buildTextField(
                        controller: _nombre,
                        label: 'Nombre',
                        icon: Icons.person_outline_rounded,
                        validator: _req,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.givenName],
                      ),
                      const SizedBox(height: 18),
                      _buildTextField(
                        controller: _apellido,
                        label: 'Apellido',
                        icon: Icons.badge_outlined,
                        validator: _req,
                        textCapitalization: TextCapitalization.words,
                        autofillHints: const [AutofillHints.familyName],
                      ),
                      const SizedBox(height: 18),
                      _buildTextField(
                        controller: _telefono,
                        label: 'Teléfono',
                        icon: Icons.phone_outlined,
                        keyboardType: TextInputType.phone,
                        autofillHints: const [AutofillHints.telephoneNumber],
                      ),
                      const SizedBox(height: 18),
                      _buildTextField(
                        controller: _ocupacion,
                        label: 'Ocupación',
                        icon: Icons.work_outline_rounded,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: 18),
                      _buildLabel('Sexo', Icons.transgender_rounded),
                      const SizedBox(height: 10),
                      Container(
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(18),
                          border: Border.all(
                            color: const Color(0xFFD4C5E8),
                            width: 1.5,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB8A8D9).withOpacity(0.15),
                              blurRadius: 12,
                              offset: const Offset(0, 4),
                            ),
                          ],
                        ),
                        child: DropdownButtonFormField<String>(
                          initialValue: _sexo,
                          decoration: InputDecoration(
                            contentPadding: const EdgeInsets.symmetric(
                              horizontal: 20,
                              vertical: 18,
                            ),
                            border: InputBorder.none,
                            hintText: 'Selecciona una opción',
                            hintStyle: TextStyle(
                              color: const Color(0xFF7B68A8).withOpacity(0.4),
                              fontSize: 15,
                            ),
                          ),
                          dropdownColor: const Color(0xFFF5F0FF),
                          items: const [
                            DropdownMenuItem(
                              value: 'Femenino',
                              child: Text('Femenino',
                                  style: TextStyle(color: Color(0xFF7B68A8))),
                            ),
                            DropdownMenuItem(
                              value: 'Masculino',
                              child: Text('Masculino',
                                  style: TextStyle(color: Color(0xFF7B68A8))),
                            ),
                            DropdownMenuItem(
                              value: 'Otro',
                              child: Text('Otro / Prefiero no decir',
                                  style: TextStyle(color: Color(0xFF7B68A8))),
                            ),
                          ],
                          onChanged: (v) => setState(() => _sexo = v),
                        ),
                      ),
                      const SizedBox(height: 18),
                      _buildTextField(
                        controller: _edad,
                        label: 'Edad',
                        icon: Icons.cake_outlined,
                        keyboardType: TextInputType.number,
                      ),
                      const SizedBox(height: 28),
                      _buildLabel('Escala de dolor', Icons.healing_rounded),
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(24),
                        decoration: BoxDecoration(
                          color: Colors.white.withOpacity(0.85),
                          borderRadius: BorderRadius.circular(24),
                          border: Border.all(
                            color: const Color(0xFFD4C5E8),
                            width: 2,
                          ),
                          boxShadow: [
                            BoxShadow(
                              color: const Color(0xFFB8A8D9).withOpacity(0.2),
                              blurRadius: 16,
                              offset: const Offset(0, 6),
                            ),
                          ],
                        ),
                        child: Column(
                          children: [
                            Container(
                              width: 80,
                              height: 80,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                gradient: LinearGradient(
                                  colors: [
                                    const Color(0xFFB8A8D9).withOpacity(0.2),
                                    const Color(0xFFD4C5E8).withOpacity(0.3),
                                  ],
                                  begin: Alignment.topLeft,
                                  end: Alignment.bottomRight,
                                ),
                                border: Border.all(
                                  color: const Color(0xFFB8A8D9),
                                  width: 3,
                                ),
                                boxShadow: [
                                  BoxShadow(
                                    color: const Color(0xFFB8A8D9)
                                        .withOpacity(0.3),
                                    blurRadius: 12,
                                    offset: const Offset(0, 4),
                                  ),
                                ],
                              ),
                              child: Center(
                                child: Text(
                                  '$_dolor',
                                  style: const TextStyle(
                                    fontSize: 32,
                                    fontWeight: FontWeight.bold,
                                    color: Color(0xFF7B68A8),
                                  ),
                                ),
                              ),
                            ),
                            const SizedBox(height: 20),
                            SliderTheme(
                              data: SliderTheme.of(context).copyWith(
                                activeTrackColor: const Color(0xFFB8A8D9),
                                inactiveTrackColor: const Color(0xFFE8DDF5),
                                thumbColor: const Color(0xFF7B68A8),
                                overlayColor:
                                    const Color(0xFFB8A8D9).withOpacity(0.2),
                                thumbShape: const RoundSliderThumbShape(
                                  enabledThumbRadius: 14,
                                ),
                                trackHeight: 8,
                              ),
                              child: Slider(
                                value: _dolor.toDouble(),
                                min: 0,
                                max: 10,
                                divisions: 10,
                                label: '$_dolor',
                                onChanged: (v) =>
                                    setState(() => _dolor = v.round()),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Row(
                              mainAxisAlignment: MainAxisAlignment.spaceBetween,
                              children: [
                                _buildPainLabel('Sin dolor', '0'),
                                _buildPainLabel('Máximo', '10'),
                              ],
                            ),
                          ],
                        ),
                      ),
                      const SizedBox(height: 28),
                      _buildTextField(
                        controller: _motivo,
                        label: 'Motivo de consulta',
                        icon: Icons.notes_rounded,
                        maxLines: 4,
                        textCapitalization: TextCapitalization.sentences,
                      ),
                      const SizedBox(height: 32),
                    ],
                  ),
                ),
              ),
              Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  color: const Color(0xFFF5F0FF).withOpacity(0.9),
                  boxShadow: [
                    BoxShadow(
                      color: const Color(0xFFB8A8D9).withOpacity(0.1),
                      blurRadius: 12,
                      offset: const Offset(0, -4),
                    ),
                  ],
                ),
                child: SafeArea(
                  top: false,
                  child: Container(
                    width: double.infinity,
                    height: 58,
                    decoration: BoxDecoration(
                      gradient: const LinearGradient(
                        colors: [Color(0xFFB8A8D9), Color(0xFF9B8BC4)],
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                      ),
                      borderRadius: BorderRadius.circular(18),
                      boxShadow: [
                        BoxShadow(
                          color: const Color(0xFFB8A8D9).withOpacity(0.4),
                          blurRadius: 16,
                          offset: const Offset(0, 6),
                        ),
                      ],
                    ),
                    child: Material(
                      color: Colors.transparent,
                      child: InkWell(
                        onTap: () async {
                          if (!_formKey.currentState!.validate()) return;
                          final supa = SupabaseService().client;
                          final uid = supa.auth.currentUser?.id;
                          if (uid == null) {
                            _showSnackBar(context, 'Inicia sesión primero',
                                isError: true);
                            return;
                          }
                          try {
                            await supa.from('historias_clinicas').insert({
                              'user_id': uid,
                              'nombre': _nombre.text.trim(),
                              'apellido': _apellido.text.trim(),
                              'telefono': _telefono.text.trim().isEmpty
                                  ? null
                                  : _telefono.text.trim(),
                              'ocupacion': _ocupacion.text.trim().isEmpty
                                  ? null
                                  : _ocupacion.text.trim(),
                              'sexo': _sexo,
                              'edad': int.tryParse(_edad.text),
                              'escala_dolor': _dolor,
                              'motivo_consulta': _motivo.text.trim(),
                            });
                            if (!mounted) return;
                            _showSnackBar(
                                context, '✨ Historia guardada exitosamente');
                            context.go('/scan');
                          } catch (e) {
                            _showSnackBar(context, 'Error al guardar: $e',
                                isError: true);
                          }
                        },
                        borderRadius: BorderRadius.circular(18),
                        child: const Center(
                          child: Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              Icon(Icons.check_circle_outline_rounded,
                                  color: Colors.white, size: 24),
                              SizedBox(width: 10),
                              Text(
                                'Guardar y continuar',
                                style: TextStyle(
                                  color: Colors.white,
                                  fontSize: 17,
                                  fontWeight: FontWeight.w600,
                                  letterSpacing: 0.3,
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildLabel(String text, IconData icon) {
    return Row(
      children: [
        Icon(icon, size: 20, color: const Color(0xFF7B68A8).withOpacity(0.7)),
        const SizedBox(width: 8),
        Text(
          text,
          style: const TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: Color(0xFF7B68A8),
            letterSpacing: 0.2,
          ),
        ),
      ],
    );
  }

  Widget _buildPainLabel(String label, String value) {
    return Column(
      children: [
        Text(
          value,
          style: const TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.bold,
            color: Color(0xFF7B68A8),
          ),
        ),
        const SizedBox(height: 2),
        Text(
          label,
          style: TextStyle(
            fontSize: 12,
            color: const Color(0xFF7B68A8).withOpacity(0.6),
          ),
        ),
      ],
    );
  }

  Widget _buildTextField({
    required TextEditingController controller,
    required String label,
    required IconData icon,
    String? Function(String?)? validator,
    TextInputType? keyboardType,
    int maxLines = 1,
    TextCapitalization textCapitalization = TextCapitalization.none,
    List<String>? autofillHints,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildLabel(label, icon),
        const SizedBox(height: 10),
        Container(
          decoration: BoxDecoration(
            color: Colors.white.withOpacity(0.85),
            borderRadius: BorderRadius.circular(18),
            border: Border.all(
              color: const Color(0xFFD4C5E8),
              width: 1.5,
            ),
            boxShadow: [
              BoxShadow(
                color: const Color(0xFFB8A8D9).withOpacity(0.15),
                blurRadius: 12,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: TextFormField(
            controller: controller,
            validator: validator,
            keyboardType: keyboardType,
            maxLines: maxLines,
            textCapitalization: textCapitalization,
            autofillHints: autofillHints,
            style: const TextStyle(
              color: Color(0xFF7B68A8),
              fontSize: 15,
            ),
            decoration: InputDecoration(
              contentPadding: EdgeInsets.symmetric(
                horizontal: 20,
                vertical: maxLines > 1 ? 18 : 18,
              ),
              border: InputBorder.none,
              hintStyle: TextStyle(
                color: const Color(0xFF7B68A8).withOpacity(0.4),
                fontSize: 15,
              ),
            ),
          ),
        ),
      ],
    );
  }

  void _showSnackBar(BuildContext context, String message,
      {bool isError = false}) {
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: Text(message),
        backgroundColor:
            isError ? const Color(0xFFE57373) : const Color(0xFF9B8BC4),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
        margin: const EdgeInsets.all(16),
      ),
    );
  }
}
