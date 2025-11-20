// lib/screens/scan/scan_screen_web.dart
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/facial_analyzer_web_service.dart';
import '../../services/dataset_manager_service.dart';
import '../services/app_header.dart';

class ScanScreenWeb extends StatefulWidget {
  const ScanScreenWeb({super.key});

  @override
  State<ScanScreenWeb> createState() => _ScanScreenWebState();
}

class _ScanScreenWebState extends State<ScanScreenWeb> {
  final _analyzer = FacialAnalyzerWebService();
  final _datasetManager = DatasetManagerService();

  bool _isAnalyzing = false;
  String _statusMessage = 'Selecciona una imagen para analizar';
  html.VideoElement? _videoElement;
  html.MediaStream? _stream;
  bool _cameraActive = false;

  @override
  void initState() {
    super.initState();
    _initCamera();
  }

  Future<void> _initCamera() async {
    try {
      await _analyzer.init();

      // Crear elemento de video
      _videoElement = html.VideoElement()
        ..autoplay = true
        ..style.width = '100%'
        ..style.height = '100%'
        ..style.objectFit = 'cover';

      // Registrar el elemento de video con Flutter Web
      ui_web.platformViewRegistry.registerViewFactory(
        'video-element',
        (int viewId) => _videoElement!,
      );

      setState(() {});
    } catch (e) {
      print('Error inicializando cámara: $e');
    }
  }

  Future<void> _startCamera() async {
    try {
      // Solicitar acceso a la cámara
      _stream = await html.window.navigator.mediaDevices?.getUserMedia({
        'video': {'facingMode': 'user'},
        'audio': false,
      });

      if (_stream != null && _videoElement != null) {
        _videoElement!.srcObject = _stream;
        setState(() {
          _cameraActive = true;
          _statusMessage = 'Cámara activa - Captura tu rostro';
        });
      }
    } catch (e) {
      setState(() {
        _statusMessage = 'Error al acceder a la cámara: $e';
      });
    }
  }

  Future<void> _stopCamera() async {
    if (_stream != null) {
      _stream!.getTracks().forEach((track) => track.stop());
      _stream = null;
    }

    if (_videoElement != null) {
      _videoElement!.srcObject = null;
    }

    setState(() {
      _cameraActive = false;
      _statusMessage = 'Cámara detenida';
    });
  }

  Future<void> _captureFromCamera() async {
    if (_videoElement == null || !_cameraActive) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Primero inicia la cámara')),
      );
      return;
    }

    setState(() {
      _isAnalyzing = true;
      _statusMessage = 'Capturando y analizando...';
    });

    try {
      // Crear canvas para capturar frame del video
      final canvas = html.CanvasElement(
        width: _videoElement!.videoWidth,
        height: _videoElement!.videoHeight,
      );

      final ctx = canvas.context2D;
      ctx.drawImage(_videoElement!, 0, 0);

      // Convertir a imagen
      final dataUrl = canvas.toDataUrl('image/jpeg', 0.9);

      // Crear elemento de imagen para analizar
      final img = html.ImageElement()
        ..src = dataUrl;

      await img.onLoad.first;

      // Analizar el rostro
      final result = await _analyzer.analyzeFaceFromImageElement(img);

      if (!mounted) return;

      // Navegar a resultados
      context.push('/diagnosis-result', extra: {
        'result': result,
        'imageDataUrl': dataUrl,
      });

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al analizar: $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _statusMessage = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _uploadFromComputer() async {
    setState(() {
      _isAnalyzing = true;
      _statusMessage = 'Selecciona una imagen...';
    });

    try {
      final images = await _datasetManager.selectImagesFromComputer();

      if (images.isEmpty) {
        setState(() {
          _isAnalyzing = false;
          _statusMessage = 'No se seleccionó ninguna imagen';
        });
        return;
      }

      final imageData = images.first['data'];

      setState(() {
        _statusMessage = 'Analizando imagen...';
      });

      // Analizar desde URL
      final result = await _analyzer.analyzeFaceFromUrl(imageData);

      if (!mounted) return;

      // Navegar a resultados
      context.push('/diagnosis-result', extra: {
        'result': result,
        'imageDataUrl': imageData,
      });

    } catch (e) {
      if (!mounted) return;

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error: $e'),
          backgroundColor: Colors.red,
        ),
      );

      setState(() {
        _statusMessage = 'Error: $e';
      });
    } finally {
      if (mounted) {
        setState(() {
          _isAnalyzing = false;
        });
      }
    }
  }

  Future<void> _uploadImage() async {
    await _uploadFromComputer();
  }

  @override
  void dispose() {
    _stopCamera();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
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
              // Header superior
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 20),
                child: Row(
                  children: [
                    IconButton(
                      icon: const Icon(Icons.arrow_back, color: Color(0xFF7B68A8)),
                      onPressed: () => context.pop(),
                    ),
                    const Expanded(
                      child: Text(
                        'Análisis Facial',
                        textAlign: TextAlign.center,
                        style: TextStyle(
                          fontSize: 24,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF7B68A8),
                        ),
                      ),
                    ),
                    const SizedBox(width: 48),
                  ],
                ),
              ),

              // Contenido principal a dos columnas
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // ========== COLUMNA IZQUIERDA - CÁMARA ==========
                      Expanded(
                        flex: 6,
                        child: Container(
                          decoration: BoxDecoration(
                            color: Colors.black,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFFD4C5E8),
                              width: 3,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: const Color(0xFFB8A8D9).withValues(alpha: 0.3),
                                blurRadius: 20,
                                offset: const Offset(0, 8),
                              ),
                            ],
                          ),
                          child: ClipRRect(
                            borderRadius: BorderRadius.circular(24),
                            child: Stack(
                              children: [
                                // Vista de cámara o placeholder
                                if (_cameraActive)
                                  const Positioned.fill(
                                    child: HtmlElementView(viewType: 'video-element'),
                                  )
                                else
                                  _buildPlaceholder(),

                                // Guías faciales
                                if (_cameraActive)
                                  Positioned.fill(
                                    child: CustomPaint(
                                      painter: FaceGuidelinePainter(),
                                    ),
                                  ),

                                // Instrucción superior
                                Positioned(
                                  top: 24,
                                  left: 24,
                                  right: 24,
                                  child: Container(
                                    padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
                                    decoration: BoxDecoration(
                                      color: Colors.black.withValues(alpha: 0.7),
                                      borderRadius: BorderRadius.circular(16),
                                      border: Border.all(
                                        color: Colors.purple.withValues(alpha: 0.6),
                                        width: 2,
                                      ),
                                    ),
                                    child: Row(
                                      mainAxisAlignment: MainAxisAlignment.center,
                                      children: [
                                        const Icon(
                                          Icons.face_retouching_natural,
                                          color: Colors.purple,
                                          size: 28,
                                        ),
                                        const SizedBox(width: 12),
                                        Text(
                                          _cameraActive
                                              ? 'Centra tu rostro en el óvalo'
                                              : 'Inicia la cámara o sube una imagen',
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 16,
                                            fontWeight: FontWeight.w500,
                                          ),
                                        ),
                                      ],
                                    ),
                                  ),
                                ),

                                // Indicador de análisis
                                if (_isAnalyzing)
                                  Positioned(
                                    bottom: 24,
                                    left: 24,
                                    right: 24,
                                    child: Container(
                                      padding: const EdgeInsets.all(18),
                                      decoration: BoxDecoration(
                                        color: Colors.purple.withValues(alpha: 0.95),
                                        borderRadius: BorderRadius.circular(18),
                                        boxShadow: [
                                          BoxShadow(
                                            color: Colors.purple.withValues(alpha: 0.5),
                                            blurRadius: 15,
                                            spreadRadius: 2,
                                          ),
                                        ],
                                      ),
                                      child: const Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          SizedBox(
                                            width: 24,
                                            height: 24,
                                            child: CircularProgressIndicator(
                                              color: Colors.white,
                                              strokeWidth: 3,
                                            ),
                                          ),
                                          SizedBox(width: 16),
                                          Text(
                                            'Analizando tu rostro...',
                                            style: TextStyle(
                                              color: Colors.white,
                                              fontSize: 18,
                                              fontWeight: FontWeight.bold,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),

                                // Mensaje de estado inferior
                                if (!_isAnalyzing)
                                  Positioned(
                                    bottom: 24,
                                    left: 24,
                                    right: 24,
                                    child: Container(
                                      padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                                      decoration: BoxDecoration(
                                        color: Colors.cyan.withValues(alpha: 0.85),
                                        borderRadius: BorderRadius.circular(16),
                                      ),
                                      child: Row(
                                        mainAxisAlignment: MainAxisAlignment.center,
                                        children: [
                                          const Icon(
                                            Icons.info_outline,
                                            color: Colors.white,
                                            size: 20,
                                          ),
                                          const SizedBox(width: 10),
                                          Expanded(
                                            child: Text(
                                              _statusMessage,
                                              style: const TextStyle(
                                                color: Colors.white,
                                                fontSize: 14,
                                                fontWeight: FontWeight.w500,
                                              ),
                                              textAlign: TextAlign.center,
                                            ),
                                          ),
                                        ],
                                      ),
                                    ),
                                  ),
                              ],
                            ),
                          ),
                        ),
                      ),

                      const SizedBox(width: 24),

                      // ========== COLUMNA DERECHA - CONTROLES ==========
                      Expanded(
                        flex: 2,
                        child: Container(
                          padding: const EdgeInsets.all(24),
                          decoration: BoxDecoration(
                            color: Colors.white,
                            borderRadius: BorderRadius.circular(24),
                            border: Border.all(
                              color: const Color(0xFFD4C5E8),
                              width: 2,
                            ),
                            boxShadow: [
                              BoxShadow(
                                color:
                                    const Color(0xFFB8A8D9).withValues(alpha: 0.2),
                                blurRadius: 15,
                                offset: const Offset(0, 5),
                              ),
                            ],
                          ),
                          child: Column(
                            mainAxisAlignment: MainAxisAlignment.center,
                            crossAxisAlignment: CrossAxisAlignment.stretch,
                            children: [
                              // Icono y título
                              Container(
                                width: 70,
                                height: 70,
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF5F0FF),
                                  shape: BoxShape.circle,
                                  border: Border.all(
                                    color: const Color(0xFFD4C5E8),
                                    width: 2,
                                  ),
                                ),
                                child: const Icon(
                                  Icons.face_retouching_natural,
                                  size: 35,
                                  color: Color(0xFFB8A8D9),
                                ),
                              ),
                              const SizedBox(height: 16),
                              const Text(
                                'Análisis Facial',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: Color(0xFF7B68A8),
                                  fontSize: 26,
                                  fontWeight: FontWeight.bold,
                                ),
                              ),
                              const SizedBox(height: 8),
                              Text(
                                'Captura o sube una imagen de tu rostro',
                                textAlign: TextAlign.center,
                                style: TextStyle(
                                  color: const Color(0xFF7B68A8)
                                      .withValues(alpha: 0.7),
                                  fontSize: 13,
                                ),
                              ),
                              const SizedBox(height: 28),

                              // Botón Iniciar/Detener Cámara
                              _buildGradientButton(
                                onPressed: _isAnalyzing
                                    ? null
                                    : (_cameraActive
                                        ? _stopCamera
                                        : _startCamera),
                                icon: _cameraActive
                                    ? Icons.videocam_off
                                    : Icons.videocam,
                                label: _cameraActive
                                    ? 'Detener Cámara'
                                    : 'Iniciar Cámara',
                                colors: _cameraActive
                                    ? [
                                        const Color(0xFFE57373),
                                        const Color(0xFFEF5350),
                                      ]
                                    : [
                                        const Color(0xFF81C784),
                                        const Color(0xFF66BB6A),
                                      ],
                                isLoading: false,
                              ),
                              const SizedBox(height: 12),

                              // Botón Capturar
                              _buildGradientButton(
                                onPressed: _isAnalyzing || !_cameraActive
                                    ? null
                                    : _captureFromCamera,
                                icon: Icons.camera_alt,
                                label: 'Capturar',
                                colors: const [
                                  Color(0xFFB8A8D9),
                                  Color(0xFF9B8BC4),
                                ],
                                isLoading: _isAnalyzing,
                              ),
                              const SizedBox(height: 12),

                              // Botón Subir Imagen
                              _buildGradientButton(
                                onPressed:
                                    _isAnalyzing ? null : _uploadImage,
                                icon: Icons.upload_file,
                                label: 'Subir Imagen',
                                colors: const [
                                  Color(0xFF90CAF9),
                                  Color(0xFF64B5F6),
                                ],
                                isLoading: false,
                              ),
                              const SizedBox(height: 12),

                              // Botón Dataset
                              _buildGradientButton(
                                onPressed: () =>
                                    context.push('/dataset-manager'),
                                icon: Icons.dataset,
                                label: 'Gestionar Dataset',
                                colors: const [
                                  Color(0xFF80CBC4),
                                  Color(0xFF4DB6AC),
                                ],
                                isLoading: false,
                              ),

                              const SizedBox(height: 28),

                              // Tip informativo
                              Container(
                                padding: const EdgeInsets.all(14),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFFFF9E6),
                                  borderRadius: BorderRadius.circular(12),
                                  border: Border.all(
                                    color: const Color(0xFFFFE082),
                                    width: 1,
                                  ),
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      Icons.lightbulb_outline,
                                      color: Colors.amber[700],
                                      size: 22,
                                    ),
                                    const SizedBox(width: 10),
                                    Expanded(
                                      child: Text(
                                        'Tip: Buena iluminación mejora la precisión',
                                        style: TextStyle(
                                          color: Colors.amber[900],
                                          fontSize: 11,
                                          fontWeight: FontWeight.w500,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildGradientButton({
    required VoidCallback? onPressed,
    required IconData icon,
    required String label,
    required List<Color> colors,
    required bool isLoading,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(16),
        child: Container(
          height: 54,
          decoration: BoxDecoration(
            gradient: onPressed == null
                ? LinearGradient(
                    colors: [Colors.grey[300]!, Colors.grey[400]!],
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  )
                : LinearGradient(
                    colors: colors,
                    begin: Alignment.topLeft,
                    end: Alignment.bottomRight,
                  ),
            borderRadius: BorderRadius.circular(16),
            boxShadow: onPressed != null
                ? [
                    BoxShadow(
                      color: colors[0].withValues(alpha: 0.4),
                      blurRadius: 12,
                      offset: const Offset(0, 4),
                    ),
                  ]
                : [],
          ),
          child: Center(
            child: isLoading
                ? const SizedBox(
                    width: 22,
                    height: 22,
                    child: CircularProgressIndicator(
                      strokeWidth: 2.5,
                      valueColor: AlwaysStoppedAnimation(Colors.white),
                    ),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      Icon(icon, size: 22, color: Colors.white),
                      const SizedBox(width: 10),
                      Text(
                        label,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: Colors.white,
                          letterSpacing: 0.3,
                        ),
                      ),
                    ],
                  ),
          ),
        ),
      ),
    );
  }

  Widget _buildHeader() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 28),
      child: Column(
        children: [
          Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: Colors.white.withValues(alpha: 0.9),
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: const Color(0xFFB8A8D9).withValues(alpha: 0.3),
                  blurRadius: 20,
                  offset: const Offset(0, 8),
                ),
              ],
            ),
            child: const Icon(
              Icons.face_retouching_natural,
              color: Color(0xFFB8A8D9),
              size: 35,
            ),
          ),
          const SizedBox(height: 16),
          const Text(
            'Análisis Facial',
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w700,
              color: Color(0xFF7B68A8),
              letterSpacing: 0.5,
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Captura o sube una imagen de tu rostro',
            style: TextStyle(
              fontSize: 15,
              color: const Color(0xFF7B68A8).withValues(alpha: 0.7),
              fontWeight: FontWeight.w400,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildPlaceholder() {
    return Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            Icons.camera_alt_outlined,
            size: 80,
            color: Colors.white.withValues(alpha: 0.3),
          ),
          const SizedBox(height: 16),
          Text(
            'Inicia la cámara o sube una imagen',
            style: TextStyle(
              color: Colors.white.withValues(alpha: 0.7),
              fontSize: 16,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons() {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Column(
        children: [
          // Botón de cámara
          if (!_cameraActive)
            _buildButton(
              icon: Icons.videocam,
              label: 'Iniciar Cámara',
              onTap: _isAnalyzing ? null : _startCamera,
            )
          else
            Row(
              children: [
                Expanded(
                  child: _buildButton(
                    icon: Icons.camera,
                    label: 'Capturar',
                    onTap: _isAnalyzing ? null : _captureFromCamera,
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: _buildButton(
                    icon: Icons.stop,
                    label: 'Detener',
                    onTap: _isAnalyzing ? null : _stopCamera,
                    color: Colors.red,
                  ),
                ),
              ],
            ),

          const SizedBox(height: 12),

          // Botón de subir imagen
          _buildButton(
            icon: Icons.upload_file,
            label: 'Subir Imagen',
            onTap: _isAnalyzing ? null : _uploadFromComputer,
          ),

          const SizedBox(height: 12),

          // Botón de gestión de dataset
          _buildButton(
            icon: Icons.dataset_outlined,
            label: 'Gestionar Dataset',
            onTap: _isAnalyzing ? null : () => context.push('/dataset-manager'),
            color: const Color(0xFF7B68A8),
          ),
        ],
      ),
    );
  }

  Widget _buildButton({
    required IconData icon,
    required String label,
    required VoidCallback? onTap,
    Color? color,
  }) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(18),
        child: Container(
          height: 56,
          decoration: BoxDecoration(
            gradient: LinearGradient(
              colors: color != null
                  ? [color, color.withValues(alpha: 0.8)]
                  : [const Color(0xFFB8A8D9), const Color(0xFF9B8BC4)],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            borderRadius: BorderRadius.circular(18),
            boxShadow: [
              BoxShadow(
                color: (color ?? const Color(0xFFB8A8D9)).withValues(alpha: 0.4),
                blurRadius: 16,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(icon, color: Colors.white, size: 24),
              const SizedBox(width: 10),
              Text(
                label,
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                  letterSpacing: 0.3,
                ),
              ),
              if (_isAnalyzing) ...[
                const SizedBox(width: 10),
                const SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation<Color>(Colors.white),
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

// Pintor de guía facial con simetría
class FaceGuidelinePainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final centerX = size.width / 2;
    final centerY = size.height / 2;

    // Línea vertical central (simetría)
    final centerLinePaint = Paint()
      ..color = Colors.cyan.withOpacity(0.7)
      ..strokeWidth = 2
      ..style = PaintingStyle.stroke;

    canvas.drawLine(
      Offset(centerX, size.height * 0.2),
      Offset(centerX, size.height * 0.8),
      centerLinePaint,
    );

    // Líneas horizontales de guía
    final guidePaint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    // Línea de ojos
    canvas.drawLine(
      Offset(size.width * 0.2, size.height * 0.35),
      Offset(size.width * 0.8, size.height * 0.35),
      guidePaint,
    );

    // Línea de nariz
    canvas.drawLine(
      Offset(size.width * 0.3, size.height * 0.5),
      Offset(size.width * 0.7, size.height * 0.5),
      guidePaint,
    );

    // Línea de boca
    canvas.drawLine(
      Offset(size.width * 0.25, size.height * 0.65),
      Offset(size.width * 0.75, size.height * 0.65),
      guidePaint,
    );

    // Óvalo facial
    final ovalPaint = Paint()
      ..color = Colors.purple.withOpacity(0.5)
      ..strokeWidth = 3
      ..style = PaintingStyle.stroke;

    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(centerX, centerY),
        width: size.width * 0.65,
        height: size.height * 0.75,
      ),
      ovalPaint,
    );

    // Puntos de referencia (ojos, nariz, boca)
    final pointPaint = Paint()
      ..color = Colors.white.withOpacity(0.8)
      ..style = PaintingStyle.fill;

    // Ojos
    canvas.drawCircle(Offset(size.width * 0.35, size.height * 0.35), 4, pointPaint);
    canvas.drawCircle(Offset(size.width * 0.65, size.height * 0.35), 4, pointPaint);

    // Nariz
    canvas.drawCircle(Offset(centerX, size.height * 0.5), 4, pointPaint);

    // Boca
    canvas.drawCircle(Offset(size.width * 0.4, size.height * 0.65), 3, pointPaint);
    canvas.drawCircle(Offset(size.width * 0.6, size.height * 0.65), 3, pointPaint);
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}

