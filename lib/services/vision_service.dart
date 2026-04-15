import 'package:google_mlkit_face_detection/google_mlkit_face_detection.dart';
import 'package:google_mlkit_object_detection/google_mlkit_object_detection.dart';
import 'package:flutter/foundation.dart';
import 'dart:io' as io;

class VisionService {
  late FaceDetector _faceDetector;
  late ObjectDetector _objectDetector;

  VisionService() {
    if (!kIsWeb) {
      _faceDetector = FaceDetector(
        options: FaceDetectorOptions(
          enableClassification: true,
          enableLandmarks: true,
        ),
      );

      final options = ObjectDetectorOptions(
        mode: DetectionMode.stream,
        classifyObjects: true,
        multipleObjects: true,
      );
      _objectDetector = ObjectDetector(options: options);
    }
  }

  Future<Map<String, dynamic>> analyzeFrame(InputImage inputImage) async {
    if (kIsWeb) return {'faces': [], 'objects': []};

    final List<Face> faces = await _faceDetector.processImage(inputImage);
    final List<DetectedObject> objects = await _objectDetector.processImage(
      inputImage,
    );

    return {
      'faces': faces.map(_mapFace).toList(),
      'objects': objects.map(_mapObject).toList(),
    };
  }

  Map<String, dynamic> _mapFace(Face face) {
    String emotion = 'Serio';
    final smile = face.smilingProbability ?? 0;
    final leftEye = face.leftEyeOpenProbability ?? 1;
    final rightEye = face.rightEyeOpenProbability ?? 1;

    if (smile > 0.7) {
      emotion = 'Muy Feliz';
    } else if (smile > 0.3) {
      emotion = 'Alegre';
    } else if (smile < 0.1) {
      if (leftEye < 0.5 && rightEye < 0.5) {
        emotion = 'Cansado / Triste';
      } else {
        emotion = 'Preocupado';
      }
    }

    // Detección simple de sorpresa basado en apertura de ojos
    if (leftEye > 0.95 && rightEye > 0.95 && smile < 0.2) {
      emotion = 'Sorprendido / Alerta';
    }

    return {
      'boundingBox': {
        'left': face.boundingBox.left,
        'top': face.boundingBox.top,
        'right': face.boundingBox.right,
        'bottom': face.boundingBox.bottom,
      },
      'emotion': emotion,
      'smilingProbability': face.smilingProbability,
      'eyesOpenProbability': (leftEye + rightEye) / 2,
    };
  }

  Map<String, dynamic> _mapObject(DetectedObject obj) {
    // Intentar traducir o mejorar etiquetas comunes
    final labels = obj.labels.map((l) {
      final text = l.text.toLowerCase();
      if (text.contains('person')) return 'Persona';
      if (text.contains('car')) return 'Vehículo';
      if (text.contains('dog') || text.contains('cat')) return 'Animal';
      if (text.contains('bike') || text.contains('motorcycle')) return 'Transporte';
      return l.text;
    }).toList();

    return {
      'boundingBox': {
        'left': obj.boundingBox.left,
        'top': obj.boundingBox.top,
        'right': obj.boundingBox.right,
        'bottom': obj.boundingBox.bottom,
      },
      'labels': labels.isNotEmpty ? labels : ['Objeto Desconocido'],
      'trackingId': obj.trackingId,
      'confidence': obj.labels.isNotEmpty ? obj.labels.first.confidence : 0,
    };
  }

  /// Procesa un archivo de imagen estático y retorna los resultados
  Future<Map<String, dynamic>> analyzeImageFile(io.File file) async {
    if (kIsWeb) return {'faces': [], 'objects': []};
    final inputImage = InputImage.fromFile(file);
    return await analyzeFrame(inputImage);
  }

  void dispose() {
    if (!kIsWeb) {
      _faceDetector.close();
      _objectDetector.close();
    }
  }
}
