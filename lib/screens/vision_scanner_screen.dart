import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import '../services/camera_service.dart';
import '../services/vision_service.dart';
import '../widgets/vision_overlay_painter.dart';
import '../services/report_service.dart';
import 'package:supabase_flutter/supabase_flutter.dart';
import 'dart:io';
import '../theme/app_theme.dart';
import '../widgets/brutalist_button.dart';

class VisionScannerScreen extends StatefulWidget {
  const VisionScannerScreen({super.key});

  @override
  State<VisionScannerScreen> createState() => _VisionScannerScreenState();
}

class _VisionScannerScreenState extends State<VisionScannerScreen> {
  final CameraService _cameraService = CameraService();
  final VisionService _visionService = VisionService();
  bool _isBusy = false;
  bool _isScanning = true;
  String? _errorMessage;
  XFile? _capturedFile;
  List<Map<String, dynamic>> _faces = [];
  List<Map<String, dynamic>> _objects = [];
  Size? _imageSize;

  @override
  void initState() {
    super.initState();
    _initialize();
  }

  Future<void> _initialize() async {
    try {
      await _cameraService.initialize();
      if (mounted) {
        setState(() {});
        if (_isScanning) {
          _cameraService.startStream(_processCameraImage);
        }
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Error al iniciar cámara: $e';
        });
        debugPrint('Error de inicialización: $e');
      }
    }
  }

  void _toggleScan() {
    setState(() {
      _isScanning = !_isScanning;
      _faces = [];
      _objects = [];
    });

    if (_isScanning) {
      _cameraService.startStream(_processCameraImage);
    } else {
      _cameraService.stopStream();
    }
  }

  Future<void> _capturePhoto() async {
    if (_isScanning) {
      _cameraService.stopStream();
    }

    final file = await _cameraService.takePhoto();
    if (file != null) {
      setState(() {
        _isBusy = true;
        _capturedFile = file;
        _isScanning = false;
      });

      try {
        final results = await _visionService.analyzeImageFile(File(file.path));
        if (mounted) {
          setState(() {
            _faces = List<Map<String, dynamic>>.from(results['faces']);
            _objects = List<Map<String, dynamic>>.from(results['objects']);
          });
        }
      } catch (e) {
        debugPrint('Error analizando foto: $e');
      } finally {
        if (mounted) setState(() => _isBusy = false);
      }
    }
  }

  void _resetPhoto() {
    setState(() {
      _capturedFile = null;
      _faces = [];
      _objects = [];
      _isScanning = true;
    });
    _cameraService.startStream(_processCameraImage);
  }

  /// FIXED: try/finally garantiza que _isBusy siempre se libera,
  /// incluso si analyzeFrame lanza una excepción.
  void _processCameraImage(CameraImage image) async {
    if (_isBusy) return;
    _isBusy = true;

    try {
      final inputImage = _cameraService.inputImageFromCameraImage(image);
      if (inputImage == null) return;

      final results = await _visionService.analyzeFrame(inputImage);

      if (mounted) {
        setState(() {
          _faces = List<Map<String, dynamic>>.from(results['faces']);
          _objects = List<Map<String, dynamic>>.from(results['objects']);

          final sensorOrientation =
              _cameraService.controller?.description.sensorOrientation ?? 0;
          if (sensorOrientation == 90 || sensorOrientation == 270) {
            _imageSize = Size(image.height.toDouble(), image.width.toDouble());
          } else {
            _imageSize = Size(image.width.toDouble(), image.height.toDouble());
          }
        });
      }
    } catch (e) {
      debugPrint('Error procesando frame: $e');
    } finally {
      _isBusy = false; // ✅ Siempre se libera
    }
  }

  Future<void> _saveVisionReport() async {
    if (_faces.isEmpty && _objects.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('No hay detecciones activas para reportar.'),
        ),
      );
      return;
    }

    final user = Supabase.instance.client.auth.currentUser;
    if (user == null) return;

    try {
      await reportService.createReport(
        category: 'VISION_DETECTION',
        description:
            'Detección automática: ${_objects.length} objetos, ${_faces.length} rostros.',
        visionData: {
          'faces': _faces,
          'objects': _objects,
          'timestamp': DateTime.now().toIso8601String(),
        },
      );
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('✅ Reporte de visión guardado correctamente.'),
            backgroundColor: Colors.green,
          ),
        );
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('❌ Error al guardar el reporte: $e')),
        );
      }
    }
  }

  @override
  void dispose() {
    _cameraService.dispose();
    _visionService.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (_errorMessage != null) {
      return Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(24.0),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                const Icon(
                  Icons.error_outline,
                  color: AppTheme.accentRed,
                  size: 60,
                ),
                const SizedBox(height: 16),
                Text(
                  _errorMessage!,
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: Colors.white, fontSize: 16),
                ),
                const SizedBox(height: 24),
                BrutalistButton(
                  onPressed: () {
                    setState(() => _errorMessage = null);
                    _initialize();
                  },
                  text: 'REINTENTAR',
                  backgroundColor: AppTheme.accentYellow,
                  icon: Icons.refresh,
                ),
                const SizedBox(height: 12),
                TextButton(
                  onPressed: () => Navigator.pop(context),
                  child: const Text(
                    'VOLVER',
                    style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    if (!_cameraService.isInitialized) {
      return const Scaffold(
        backgroundColor: Colors.black,
        body: Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircularProgressIndicator(color: AppTheme.accentBlue),
              SizedBox(height: 16),
              Text(
                'Inicializando cámara...',
                style: TextStyle(color: Colors.white70, fontWeight: FontWeight.bold),
              ),
            ],
          ),
        ),
      );
    }

    final size = MediaQuery.of(context).size;

    return Scaffold(
      appBar: AppBar(
        title: const Text('IA Vision Scanner', style: TextStyle(fontWeight: FontWeight.w900)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        foregroundColor: Colors.white,
      ),
      extendBodyBehindAppBar: true,
      body: Stack(
        fit: StackFit.expand,
        children: [
          // Previsualización de la cámara o Foto capturada
          _capturedFile != null
              ? Stack(
                  fit: StackFit.expand,
                  children: [
                    Image.file(File(_capturedFile!.path), fit: BoxFit.cover),
                    if (_imageSize != null)
                      LayoutBuilder(
                        builder: (context, constraints) => CustomPaint(
                          size: Size(
                            constraints.maxWidth,
                            constraints.maxHeight,
                          ),
                          painter: VisionOverlayPainter(
                            faces: _faces,
                            objects: _objects,
                            imageSize: _imageSize!,
                            lensDirection: CameraLensDirection.back, // Estático
                          ),
                        ),
                      ),
                  ],
                )
              : Builder(
                  builder: (context) {
                    final cameraController = _cameraService.controller!;
                    final isPortrait =
                        MediaQuery.of(context).orientation ==
                        Orientation.portrait;
                    final cameraRatio = cameraController.value.aspectRatio;
                    // En retrato el AspectRatio real es el inverso
                    final previewRatio = isPortrait
                        ? (1 / cameraRatio)
                        : cameraRatio;
                    final screenRatio = size.width / size.height;

                    // Escalar para que cubra toda la pantalla sin distorsión (tipo BoxFit.cover)
                    final scale = previewRatio > screenRatio
                        ? previewRatio / screenRatio
                        : screenRatio / previewRatio;

                    return Transform.scale(
                      scale: scale,
                      child: Center(
                        child: AspectRatio(
                          aspectRatio: previewRatio,
                          child: CameraPreview(
                            cameraController,
                            child: _imageSize != null
                                ? CustomPaint(
                                    painter: VisionOverlayPainter(
                                      faces: _faces,
                                      objects: _objects,
                                      imageSize: _imageSize!,
                                      lensDirection: cameraController
                                          .description
                                          .lensDirection,
                                    ),
                                  )
                                : null,
                          ),
                        ),
                      ),
                    );
                  },
                ),

          // Controles laterales
          Positioned(
            top: 100,
            right: 16,
            child: Column(
              children: [
                _ControlIcon(
                  icon: _isScanning ? Icons.pause : Icons.play_arrow,
                  onTap: _toggleScan,
                  label: _isScanning ? 'Pausar' : 'Escanear',
                ),
                const SizedBox(height: 16),
                if (_capturedFile != null)
                  _ControlIcon(
                    icon: Icons.refresh,
                    onTap: _resetPhoto,
                    label: 'Reintentar',
                  ),
              ],
            ),
          ),

          // Indicador de procesamiento
          if (_isBusy && _capturedFile != null)
            const Center(child: CircularProgressIndicator(color: Colors.white)),

          // Controles inferiores
          Positioned(
            bottom: 40,
            left: 0,
            right: 0,
            child: Column(
              children: [
                // Badge de detecciones
                if (_faces.isNotEmpty || _objects.isNotEmpty)
                  Container(
                    margin: const EdgeInsets.only(bottom: 20),
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black,
                      borderRadius: BorderRadius.zero,
                      border: Border.all(color: Colors.white, width: 2),
                      boxShadow: const [
                        BoxShadow(color: Colors.white, offset: Offset(2, 2)),
                      ],
                    ),
                    child: Text(
                      'Detectado: ${_faces.length} 👤  ${_objects.length} 📦',
                      style: const TextStyle(
                        color: Colors.white,
                        fontWeight: FontWeight.w900,
                      ),
                    ),
                  ),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    // Botón de captura
                    if (_capturedFile == null)
                      GestureDetector(
                        onTap: _capturePhoto,
                        child: Container(
                          width: 80,
                          height: 80,
                          decoration: BoxDecoration(
                            color: Colors.transparent,
                            shape: BoxShape.circle,
                            border: Border.all(color: Colors.white, width: 4),
                          ),
                          child: Center(
                            child: Container(
                              width: 60,
                              height: 60,
                              decoration: const BoxDecoration(
                                color: Colors.white,
                                shape: BoxShape.circle,
                              ),
                            ),
                          ),
                        ),
                      ),
                    // Botón de guardar reporte
                    if (_capturedFile != null || !_isScanning)
                      BrutalistButton(
                        onPressed: _saveVisionReport,
                        icon: Icons.security,
                        text: 'GUARDAR COMO ALERTA',
                        backgroundColor: AppTheme.accentRed,
                      ),
                  ],
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ControlIcon extends StatelessWidget {
  final IconData icon;
  final VoidCallback onTap;
  final String label;

  const _ControlIcon({
    required this.icon,
    required this.onTap,
    required this.label,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        GestureDetector(
          onTap: onTap,
          child: Container(
            width: 50,
            height: 50,
            decoration: BoxDecoration(
              color: Colors.black87,
              border: Border.all(color: Colors.white, width: 2),
              boxShadow: const [
                BoxShadow(color: Colors.white, offset: Offset(2, 2)),
              ],
            ),
            child: Icon(icon, color: Colors.white),
          ),
        ),
        const SizedBox(height: 4),
        Text(
          label.toUpperCase(),
          style: const TextStyle(
            color: Colors.white,
            fontSize: 9,
            fontWeight: FontWeight.w900,
          ),
        ),
      ],
    );
  }
}
