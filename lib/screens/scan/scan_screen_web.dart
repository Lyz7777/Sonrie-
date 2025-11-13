// lib/screens/scan/scan_screen_web.dart
import 'dart:html' as html;
import 'dart:ui_web' as ui_web;
import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import '../../services/facial_analyzer_web_service.dart';
import '../../services/dataset_manager_service.dart';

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
              // Header
              _buildHeader(),

              // Camera Preview o Placeholder
              Expanded(
                child: Container(
                  margin: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    color: Colors.black,
                    borderRadius: BorderRadius.circular(24),
                    border: Border.all(
                      color: const Color(0xFFD4C5E8),
                      width: 3,
                    ),
                  ),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(21),
                    child: _cameraActive
                        ? HtmlElementView(viewType: 'video-element')
                        : _buildPlaceholder(),
                  ),
                ),
              ),

              // Status Message
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24),
                child: Text(
                  _statusMessage,
                  style: TextStyle(
                    color: const Color(0xFF7B68A8).withValues(alpha: 0.8),
                    fontSize: 14,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 20),

              // Action Buttons
              _buildActionButtons(),

              const SizedBox(height: 24),
            ],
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

