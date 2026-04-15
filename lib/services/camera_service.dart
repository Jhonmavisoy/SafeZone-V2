import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'dart:ui';
import 'package:google_mlkit_commons/google_mlkit_commons.dart';

class CameraService {
  CameraController? _controller;
  List<CameraDescription> _cameras = [];
  bool _isInitialized = false;

  CameraController? get controller => _controller;
  bool get isInitialized => _isInitialized;

  Future<void> initialize() async {
    _cameras = await availableCameras();
    if (_cameras.isEmpty) return;

    _controller = CameraController(
      _cameras.first,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: kIsWeb
          ? null
          : (defaultTargetPlatform == TargetPlatform.android
                ? ImageFormatGroup.nv21
                : ImageFormatGroup.bgra8888),
    );

    try {
      await _controller?.initialize();
      _isInitialized = true;
    } catch (e) {
      debugPrint('Error inicializando cámara: $e');
    }
  }

  Future<XFile?> takePhoto() async {
    if (!_isInitialized || _controller == null) return null;
    try {
      return await _controller?.takePicture();
    } catch (e) {
      debugPrint('Error tomando foto: $e');
      return null;
    }
  }

  /// Inicia el stream de imágenes y llama al callback por cada frame
  void startStream(Function(CameraImage) onImage) {
    if (_isInitialized && _controller != null) {
      _controller?.startImageStream(onImage);
    }
  }

  void stopStream() {
    _controller?.stopImageStream();
  }

  void dispose() {
    _controller?.dispose();
    _isInitialized = false;
  }

  /// Convierte un CameraImage a InputImage para ML Kit
  InputImage? inputImageFromCameraImage(CameraImage image) {
    if (_controller == null || _cameras.isEmpty) return null;

    final camera = _cameras.first;
    final sensorOrientation = camera.sensorOrientation;

    // Determinar rotación correcta según plataforma
    // iOS: la rotación del sensor ya incluye la orientación del dispositivo
    // Android: necesitamos tomar el valor raw del sensor
    final InputImageRotation rotation =
        InputImageRotationValue.fromRawValue(sensorOrientation) ??
        InputImageRotation.rotation90deg;

    final format =
        InputImageFormatValue.fromRawValue(image.format.raw) ??
        (defaultTargetPlatform == TargetPlatform.android
            ? InputImageFormat.nv21
            : InputImageFormat.bgra8888);

    // Concatenar todos los planos asegurando que obtenemos todos los canales de color
    final WriteBuffer allBytes = WriteBuffer();
    for (final Plane plane in image.planes) {
      allBytes.putUint8List(plane.bytes);
    }
    final bytes = allBytes.done().buffer.asUint8List();

    return InputImage.fromBytes(
      bytes: bytes,
      metadata: InputImageMetadata(
        size: Size(image.width.toDouble(), image.height.toDouble()),
        rotation: rotation,
        format: format,
        bytesPerRow: image.planes[0].bytesPerRow,
      ),
    );
  }
}
