import 'package:flutter/material.dart';

import '../../../detection/domain/models.dart';

/// Painter para renderizar overlays de detecção sobre o preview da câmera
///
/// Características:
/// - Transformação de coordenadas baseada em sensorOrientation
/// - Cores por nível de confiança (verde/amarelo/sutil)
/// - Bordas pulsantes animadas
/// - Labels de confiança (%)
class DetectionOverlayPainter extends CustomPainter {
  final List<DetectedRegion> regions;
  final int frameWidth;
  final int frameHeight;
  final int sensorOrientation;
  final double animationValue; // 0-1 para efeito pulsante

  /// Limita a exibição aos top N resultados por confiança
  static const maxDisplayRegions = 5;

  DetectionOverlayPainter({
    required this.regions,
    required this.frameWidth,
    required this.frameHeight,
    required this.sensorOrientation,
    this.animationValue = 0.0,
  });

  @override
  void paint(Canvas canvas, Size size) {
    // Ordenar por confiança e limitar
    final sortedRegions = List<DetectedRegion>.from(regions)
      ..sort((a, b) => b.confidence.compareTo(a.confidence));

    final displayRegions = sortedRegions.take(maxDisplayRegions);

    for (final region in displayRegions) {
      // 1. Transformar coordenadas
      final rect = _transformRect(region, size);

      // 2. Escolher cor baseado na confiança
      final color = _getConfidenceColor(region.confidence);

      // 3. Calcular stroke animado (pulso)
      final baseStroke = 2.5;
      final pulseStroke = baseStroke + (animationValue * 1.5);
      final pulseOpacity = 0.7 + (animationValue * 0.3);

      // 4. Desenhar borda pulsante
      final paint = Paint()
        ..color = color.withOpacity(pulseOpacity)
        ..style = PaintingStyle.stroke
        ..strokeWidth = pulseStroke;

      final rrect = RRect.fromRectAndRadius(rect, const Radius.circular(6));
      canvas.drawRRect(rrect, paint);

      // 5. Desenhar preenchimento sutil
      final fillPaint = Paint()
        ..color = color.withOpacity(0.1 + (animationValue * 0.05))
        ..style = PaintingStyle.fill;
      canvas.drawRRect(rrect, fillPaint);

      // 6. Desenhar label de confiança
      _drawConfidenceLabel(canvas, rect, region.confidence, color);
    }
  }

  /// Transforma coordenadas do frame para coordenadas da tela
  /// considerando a orientação do sensor da câmera
  Rect _transformRect(DetectedRegion region, Size size) {
    double x, y, w, h;

    if (sensorOrientation == 90) {
      // Landscape left - rotação 90° horário
      x = (frameHeight - region.y - region.height).toDouble();
      y = region.x.toDouble();
      w = region.height.toDouble();
      h = region.width.toDouble();

      final scaleX = size.width / frameHeight;
      final scaleY = size.height / frameWidth;
      x *= scaleX;
      y *= scaleY;
      w *= scaleX;
      h *= scaleY;
    } else if (sensorOrientation == 270) {
      // Landscape right - rotação 270° horário
      x = region.y.toDouble();
      y = (frameWidth - region.x - region.width).toDouble();
      w = region.height.toDouble();
      h = region.width.toDouble();

      final scaleX = size.width / frameHeight;
      final scaleY = size.height / frameWidth;
      x *= scaleX;
      y *= scaleY;
      w *= scaleX;
      h *= scaleY;
    } else if (sensorOrientation == 180) {
      // Upside down
      final scaleX = size.width / frameWidth;
      final scaleY = size.height / frameHeight;
      x = (frameWidth - region.x - region.width) * scaleX;
      y = (frameHeight - region.y - region.height) * scaleY;
      w = region.width * scaleX;
      h = region.height * scaleY;
    } else {
      // Portrait ou 0°
      final scaleX = size.width / frameWidth;
      final scaleY = size.height / frameHeight;
      x = region.x * scaleX;
      y = region.y * scaleY;
      w = region.width * scaleX;
      h = region.height * scaleY;
    }

    return Rect.fromLTWH(x, y, w, h);
  }

  /// Retorna cor baseada no nível de confiança
  ///
  /// - >= 80%: Verde (alta confiança)
  /// - 50-79%: Amarelo (média confiança)
  /// - < 50%: Branco translúcido (baixa confiança)
  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.80) {
      return const Color(0xFF4CAF50); // Green
    } else if (confidence >= 0.50) {
      return const Color(0xFFFFEB3B); // Yellow
    } else {
      return Colors.white.withOpacity(0.6);
    }
  }

  /// Desenha label com percentual de confiança
  void _drawConfidenceLabel(
    Canvas canvas,
    Rect rect,
    double confidence,
    Color color,
  ) {
    final percent = (confidence * 100).toInt();
    final text = '$percent%';

    // Background do label
    final labelRect = Rect.fromLTWH(
      rect.left,
      rect.top - 20,
      40,
      18,
    );

    final bgPaint = Paint()
      ..color = Colors.black.withOpacity(0.7)
      ..style = PaintingStyle.fill;

    canvas.drawRRect(
      RRect.fromRectAndRadius(labelRect, const Radius.circular(4)),
      bgPaint,
    );

    // Texto
    final textPainter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: color,
          fontSize: 12,
          fontWeight: FontWeight.bold,
        ),
      ),
      textDirection: TextDirection.ltr,
    );

    textPainter.layout();

    final textOffset = Offset(
      labelRect.left + (labelRect.width - textPainter.width) / 2,
      labelRect.top + (labelRect.height - textPainter.height) / 2,
    );

    textPainter.paint(canvas, textOffset);
  }

  @override
  bool shouldRepaint(covariant DetectionOverlayPainter oldDelegate) {
    return oldDelegate.regions != regions ||
        oldDelegate.sensorOrientation != sensorOrientation ||
        oldDelegate.animationValue != animationValue ||
        oldDelegate.frameWidth != frameWidth ||
        oldDelegate.frameHeight != frameHeight;
  }
}
