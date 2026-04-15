import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

class VisionOverlayPainter extends CustomPainter {
  final List<Map<String, dynamic>> faces;
  final List<Map<String, dynamic>> objects;
  final Size imageSize;
  final CameraLensDirection lensDirection;

  VisionOverlayPainter({
    required this.faces,
    required this.objects,
    required this.imageSize,
    required this.lensDirection,
  });

  @override
  void paint(Canvas canvas, Size size) {
    if (imageSize.width == 0 || imageSize.height == 0) return;

    final paintObj = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.cyanAccent;

    final paintFace = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0
      ..color = Colors.pinkAccent;

    final textStyle = const TextStyle(
      color: Colors.white,
      fontSize: 14,
      fontWeight: FontWeight.bold,
      backgroundColor: Colors.black54,
    );

    // Factores de escala para ajustar coordenadas desde la imagen a la pantalla
    final double scaleX = size.width / imageSize.width;
    final double scaleY = size.height / imageSize.height;

    // Verificar si necesitamos efecto espejo (cámara frontal)
    final bool isFront = lensDirection == CameraLensDirection.front;

    double translateX(double x) {
      if (isFront) {
        return size.width - (x * scaleX);
      }
      return x * scaleX;
    }

    double translateY(double y) {
      return y * scaleY;
    }

    // Pintar Objetos
    for (var obj in objects) {
      final rectMap = obj['boundingBox'];

      final left = translateX(isFront ? rectMap['right'] : rectMap['left']);
      final right = translateX(isFront ? rectMap['left'] : rectMap['right']);
      final top = translateY(rectMap['top']);
      final bottom = translateY(rectMap['bottom']);

      final rect = Rect.fromLTRB(left, top, right, bottom);
      canvas.drawRect(rect, paintObj);

      final label = obj['labels'].isNotEmpty
          ? obj['labels'].join(', ')
          : 'Objeto';
      final span = TextSpan(text: label, style: textStyle);
      final tp = TextPainter(
        text: span,
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(rect.left, rect.top - 20));
    }

    // Pintar Caras
    for (var face in faces) {
      final rectMap = face['boundingBox'];

      final left = translateX(isFront ? rectMap['right'] : rectMap['left']);
      final right = translateX(isFront ? rectMap['left'] : rectMap['right']);
      final top = translateY(rectMap['top']);
      final bottom = translateY(rectMap['bottom']);

      final rect = Rect.fromLTRB(left, top, right, bottom);
      canvas.drawRect(rect, paintFace);

      final emotion = face['emotion'] ?? 'Detectado';
      final span = TextSpan(
        text: '👤 $emotion',
        style: textStyle.copyWith(
          backgroundColor: Colors.pinkAccent.withValues(alpha: 0.7),
        ),
      );
      final tp = TextPainter(
        text: span,
        textAlign: TextAlign.left,
        textDirection: TextDirection.ltr,
      );
      tp.layout();
      tp.paint(canvas, Offset(rect.left, rect.top - 20));
    }
  }

  @override
  bool shouldRepaint(covariant VisionOverlayPainter oldDelegate) {
    return oldDelegate.faces != faces ||
        oldDelegate.objects != objects ||
        oldDelegate.imageSize != imageSize ||
        oldDelegate.lensDirection != lensDirection;
  }
}
