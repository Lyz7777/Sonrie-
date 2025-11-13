// lib/screens/scan/scan_screen_v2.dart
import 'dart:typed_data';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import '../../services/facial_analyzer_service.dart';

class ScanScreenV2 extends StatefulWidget {
  const ScanScreenV2({super.key});
  @override
  State<ScanScreenV2> createState() => _ScanScreenV2State();
}

class _ScanScreenV2State extends State<ScanScreenV2>
    with WidgetsBindingObserver {
  CameraController? _controller;
  List<CameraDescription>? _cameras;
  bool _busy = false;
  XFile? _lastShotFile;
  Uint8List? _lastShotBytes;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _init();
  }

  Future<void> _init() async {
    try {
      await FacialAnalyzerService().init();

      _cameras = await availableCameras();
      final front = _cameras!.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.front,
        orElse: () => _cameras!.first,
      );
      _controller = CameraController(
        front,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.jpeg,
      );
      await _controller!.initialize();
      if (!mounted) return;
      setState(() {});
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('Error al iniciar cámara: $e')),
      );
    }
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _controller?.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (_controller == null || !_controller!.value.isInitialized) return;
    if (state == AppLifecycleState.inactive) {
      _controller?.dispose();
    } else if (state == AppLifecycleState.resumed) {
      _init();
    }
  }

  Future<void> _captureAndAnalyze() async {
    if (_controller == null || !_controller!.value.isInitialized) return;
    setState(() => _busy = true);
    try {
      final file = await _controller!.takePicture();
      final bytes = await file.readAsBytes();
      _lastShotFile = file;
      _lastShotBytes = bytes;

      // Crear InputImage para ML Kit
      final inputImage = InputImage.fromFilePath(file.path);

      // Analizar con el servicio de análisis facial
      final result = await FacialAnalyzerService().analyzeFace(inputImage);

      if (!mounted) return;

      // Navegar a la pantalla de resultados con el diagnóstico completo
      // Creamos un mapa con el resultado y la ruta de la foto
      context.push('/diagnosis-result', extra: {
        'result': result,
        'photoPath': file.path,
      });

    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Error al analizar: ${e.toString()}'),
          backgroundColor: Colors.red,
        ),
      );
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _showResultSheet({
    required Uint8List imageBytes,
    required double score,
    required Map<String, dynamic> features,
  }) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (ctx) => Container(
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        ),
        child: DraggableScrollableSheet(
          expand: false,
          initialChildSize: 0.5,
          minChildSize: 0.3,
          maxChildSize: 0.85,
          builder: (ctx, scroll) => SingleChildScrollView(
            controller: scroll,
            padding: const EdgeInsets.all(24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Center(
                  child: Container(
                    width: 40,
                    height: 4,
                    decoration: BoxDecoration(
                      color: Colors.grey[300],
                      borderRadius: BorderRadius.circular(2),
                    ),
                  ),
                ),
                const SizedBox(height: 20),
                Text('Resultado del análisis',
                    style: TextStyle(
                      fontSize: 24,
                      fontWeight: FontWeight.bold,
                      color: Colors.grey[800],
                    )),
                const SizedBox(height: 16),
                ClipRRect(
                  borderRadius: BorderRadius.circular(16),
                  child: Image.memory(
                    imageBytes,
                    height: 220,
                    width: double.infinity,
                    fit: BoxFit.cover,
                  ),
                ),
                const SizedBox(height: 20),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.purple[50],
                    borderRadius: BorderRadius.circular(12),
                    border: Border.all(color: Colors.purple[200]!),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.analytics,
                          color: Colors.purple[700], size: 28),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Score de asimetría',
                                style: TextStyle(
                                    fontSize: 14, color: Colors.grey[600])),
                            const SizedBox(height: 4),
                            Text(score.toStringAsFixed(2),
                                style: TextStyle(
                                  fontSize: 28,
                                  fontWeight: FontWeight.bold,
                                  color: Colors.purple[700],
                                )),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: Colors.amber[50],
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      Icon(Icons.info_outline, color: Colors.amber[800]),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Nota: Este resultado es orientativo y no es diagnóstico médico.',
                          style:
                              TextStyle(fontSize: 13, color: Colors.grey[700]),
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 24),
                SizedBox(
                  width: double.infinity,
                  height: 50,
                  child: ElevatedButton(
                    onPressed: () => Navigator.of(ctx).pop(),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.purple[600],
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text(
                      'Aceptar',
                      style: TextStyle(
                        fontSize: 16,
                        fontWeight: FontWeight.bold,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final ready = _controller != null && _controller!.value.isInitialized;

    return Scaffold(
      backgroundColor: Colors.black,
      body: Stack(
        children: [
          if (!ready)
            Center(
              child: CircularProgressIndicator(color: Colors.purple[300]),
            )
          else
            Positioned.fill(child: CameraPreview(_controller!)),

          // Overlay morado
          Positioned.fill(
            child: Container(
              decoration: BoxDecoration(
                gradient: LinearGradient(
                  colors: [
                    Colors.purple.withOpacity(0.3),
                    Colors.transparent,
                    Colors.purple.withOpacity(0.3),
                  ],
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                ),
              ),
            ),
          ),

          // Carita arriba
          Positioned(
            top: 60,
            left: 0,
            right: 0,
            child: Center(
              child: Text(':)',
                  style: TextStyle(
                    fontSize: 48,
                    fontWeight: FontWeight.bold,
                    color: Colors.white.withOpacity(0.9),
                  )),
            ),
          ),

          // Marco + malla
          Positioned.fill(
            child: Center(
              child: SizedBox(
                width: 280,
                height: 380,
                child: Stack(
                  children: [
                    Center(
                      child: Container(
                        width: 240,
                        height: 340,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          border: Border.all(
                            color: Colors.white.withOpacity(0.7),
                            width: 3,
                          ),
                        ),
                      ),
                    ),
                    Positioned(left: 0, top: 0, child: _buildCorner(top: true, left: true)),
                    Positioned(right: 0, top: 0, child: _buildCorner(top: true, left: false)),
                    Positioned(left: 0, bottom: 0, child: _buildCorner(top: false, left: true)),
                    Positioned(right: 0, bottom: 0, child: _buildCorner(top: false, left: false)),

                    Center(child: CustomPaint(size: const Size(200, 260), painter: FaceMeshPainter())),
                  ],
                ),
              ),
            ),
          ),

          // Texto + barra
          Positioned(
            bottom: 180,
            left: 0,
            right: 0,
            child: Column(
              children: [
                const Text(
                  'ESCANÉA TU ROSTRO',
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 18, fontWeight: FontWeight.bold,
                    color: Colors.white, letterSpacing: 1.5),
                ),
                const SizedBox(height: 12),
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 60),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(8),
                    child: LinearProgressIndicator(
                      value: _busy ? null : 0.0,
                      backgroundColor: Colors.white.withOpacity(0.3),
                      valueColor: const AlwaysStoppedAnimation(Colors.white),
                      minHeight: 8,
                    ),
                  ),
                ),
              ],
            ),
          ),

          // Botones
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: SafeArea(
              child: Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Row(
                  mainAxisAlignment: MainAxisAlignment.spaceEvenly,
                  children: [
                    _buildActionButton(
                      onPressed: _busy || !ready ? null : _captureAndAnalyze,
                      icon: _busy ? null : Icons.analytics_outlined,
                      label: 'Analizar',
                      isPrimary: true,
                      isLoading: _busy,
                    ),
                    if (_lastShotBytes != null)
                      _buildActionButton(
                        onPressed: _busy
                            ? null
                            : () => _showResultSheet(
                                  imageBytes: _lastShotBytes!,
                                  score: 0.0,
                                  features: const {},
                                ),
                        icon: Icons.history,
                        label: 'Último',
                        isPrimary: false,
                        isLoading: false,
                      ),
                  ],
                ),
              ),
            ),
          ),

          // Cerrar
          Positioned(
            top: 50,
            right: 20,
            child: SafeArea(
              child: IconButton(
                onPressed: () => Navigator.of(context).pop(),
                icon: const Icon(Icons.close, color: Colors.white, size: 28),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildCorner({required bool top, required bool left}) {
    return Container(
      width: 60,
      height: 60,
      decoration: BoxDecoration(
        border: Border(
          top: top
              ? BorderSide(color: Colors.white.withOpacity(0.7), width: 4)
              : BorderSide.none,
          bottom: !top
              ? BorderSide(color: Colors.white.withOpacity(0.7), width: 4)
              : BorderSide.none,
          left: left
              ? BorderSide(color: Colors.white.withOpacity(0.7), width: 4)
              : BorderSide.none,
          right: !left
              ? BorderSide(color: Colors.white.withOpacity(0.7), width: 4)
              : BorderSide.none,
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required VoidCallback? onPressed,
    required IconData? icon,
    required String label,
    required bool isPrimary,
    required bool isLoading,
  }) {
    return ElevatedButton(
      onPressed: onPressed,
      style: ElevatedButton.styleFrom(
        backgroundColor: isPrimary ? Colors.white : Colors.white.withOpacity(0.2),
        foregroundColor: isPrimary ? Colors.purple[700] : Colors.white,
        padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 14),
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(30),
          side: isPrimary ? BorderSide.none : BorderSide(color: Colors.white.withOpacity(0.5), width: 2),
        ),
        elevation: isPrimary ? 8 : 0,
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (isLoading)
            SizedBox(
              width: 20, height: 20,
              child: CircularProgressIndicator(
                strokeWidth: 2,
                valueColor: AlwaysStoppedAnimation(Colors.purple[700]),
              ),
            )
          else if (icon != null)
            Icon(icon, size: 20),
          const SizedBox(width: 8),
          Text(label, style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
        ],
      ),
    );
  }
}

class FaceMeshPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.white.withOpacity(0.4)
      ..strokeWidth = 1.5
      ..style = PaintingStyle.stroke;

    final points = [
      Offset(size.width * 0.5, size.height * 0.15),
      Offset(size.width * 0.3, size.height * 0.25),
      Offset(size.width * 0.7, size.height * 0.25),
      Offset(size.width * 0.35, size.height * 0.35),
      Offset(size.width * 0.65, size.height * 0.35),
      Offset(size.width * 0.5, size.height * 0.5),
      Offset(size.width * 0.5, size.height * 0.7),
      Offset(size.width * 0.25, size.height * 0.55),
      Offset(size.width * 0.75, size.height * 0.55),
      Offset(size.width * 0.5, size.height * 0.9),
    ];

    final connections = [
      [0, 1, 2], [1, 3, 5], [2, 4, 5], [5, 6, 9],
      [3, 7, 9], [4, 8, 9], [7, 6, 8],
    ];

    for (var t in connections) {
      final path = Path()
        ..moveTo(points[t[0]].dx, points[t[0]].dy)
        ..lineTo(points[t[1]].dx, points[t[1]].dy)
        ..lineTo(points[t[2]].dx, points[t[2]].dy)
        ..close();
      canvas.drawPath(path, paint);
    }

    final pointPaint = Paint()
      ..color = Colors.white.withOpacity(0.6)
      ..style = PaintingStyle.fill;

    for (var p in points) {
      canvas.drawCircle(p, 3, pointPaint);
    }
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => false;
}
