import 'dart:io';
import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';

import '../models/profile_color.dart';

/// Resultado da extração de cor
class ExtractionResult {
  final ProfileColor? color;
  final String? error;
  final bool isSuccess;

  const ExtractionResult.success({required ProfileColor this.color})
      : error = null,
        isSuccess = true;

  const ExtractionResult.error(this.error)
      : color = null,
        isSuccess = false;

  @override
  String toString() =>
      isSuccess ? 'ExtractionResult.success($color)' : 'ExtractionResult.error($error)';
}

/// Serviço de extração de cor dominante de uma região da imagem
///
/// Implementa AC5 (extração de cor única) e AC6 (compensação de iluminação)
/// da US-002.
class ColorExtractionService {
  /// Tamanho da região de seleção em dp
  static const double selectionSizeDp = 80.0;

  /// Extrai a cor dominante de uma região da imagem
  ///
  /// [imagePath] - caminho da imagem JPEG
  /// [viewportCenter] - centro da região em coordenadas do viewport (0-1)
  /// [scale] - fator de zoom atual
  /// [offset] - offset de pan normalizado
  /// [viewportSize] - tamanho do viewport em pixels
  Future<ExtractionResult> extractFromImageFile({
    required String imagePath,
    required ui.Offset viewportCenter,
    required double scale,
    required ui.Offset offset,
    required ui.Size viewportSize,
  }) async {
    try {
      final file = File(imagePath);
      if (!await file.exists()) {
        return const ExtractionResult.error('Arquivo não encontrado');
      }

      final imageBytes = await file.readAsBytes();
      return extractFromBytes(
        imageBytes: imageBytes,
        viewportCenter: viewportCenter,
        scale: scale,
        offset: offset,
        viewportSize: viewportSize,
      );
    } catch (e) {
      debugPrint('Error extracting from file: $e');
      return ExtractionResult.error('Erro ao ler arquivo: $e');
    }
  }

  /// Extrai a cor dominante de bytes de imagem
  ///
  /// Performance instrumentada para validação do requisito <3000ms (D28).
  /// Logs são emitidos apenas em debug mode.
  Future<ExtractionResult> extractFromBytes({
    required Uint8List imageBytes,
    required ui.Offset viewportCenter,
    required double scale,
    required ui.Offset offset,
    required ui.Size viewportSize,
  }) async {
    // D28: Instrumentação de performance (apenas em debug)
    final Stopwatch? stopwatch = kDebugMode ? (Stopwatch()..start()) : null;

    try {
      // Decodificar imagem
      final codec = await ui.instantiateImageCodec(imageBytes);
      final frame = await codec.getNextFrame();
      final image = frame.image;

      final imageWidth = image.width.toDouble();
      final imageHeight = image.height.toDouble();

      // Calcular região na imagem original
      final regionResult = _calculateImageRegion(
        viewportCenter: viewportCenter,
        scale: scale,
        offset: offset,
        viewportSize: viewportSize,
        imageSize: ui.Size(imageWidth, imageHeight),
      );

      if (regionResult == null) {
        return const ExtractionResult.error('Região fora da imagem');
      }

      final (centerX, centerY, regionSize) = regionResult;

      // Extrair pixels da região
      final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
      if (byteData == null) {
        return const ExtractionResult.error('Falha ao ler pixels');
      }

      final pixels = _extractRegionPixels(
        byteData: byteData,
        imageWidth: image.width,
        imageHeight: image.height,
        centerX: centerX.round(),
        centerY: centerY.round(),
        regionSize: regionSize.round(),
      );

      if (pixels.isEmpty) {
        return const ExtractionResult.error('Região vazia');
      }

      // Calcular cor média
      final avgHsv = _calculateAverageHSV(pixels);

      // Aplicar compensação de iluminação
      final compensated = _compensateIllumination(avgHsv);
      final wasCompensated = compensated != avgHsv;

      // Detectar se é cor acromática
      final isAchromatic = _isAchromaticColor(compensated);

      // Converter de volta para RGB
      final rgb = _hsvToRgb(compensated);

      final result = ExtractionResult.success(
        color: ProfileColor(
          id: _generateId(),
          r: rgb.$1,
          g: rgb.$2,
          b: rgb.$3,
          h: compensated.h,
          s: compensated.s,
          v: compensated.v,
          isAchromatic: isAchromatic,
          wasCompensated: wasCompensated,
          createdAt: DateTime.now(),
        ),
      );

      // D28: Log de performance (apenas em debug)
      if (kDebugMode && stopwatch != null) {
        stopwatch.stop();
        final elapsedMs = stopwatch.elapsedMilliseconds;
        final status = elapsedMs < 3000 ? '✅' : '⚠️';
        debugPrint('🎨 Image processing: ${elapsedMs}ms $status (target: <3000ms)');
      }

      return result;
    } catch (e) {
      // D28: Log de performance em caso de erro (apenas em debug)
      if (kDebugMode && stopwatch != null) {
        stopwatch.stop();
        debugPrint('🎨 Image processing FAILED after ${stopwatch.elapsedMilliseconds}ms: $e');
      }
      debugPrint('Error extracting color: $e');
      return ExtractionResult.error('Erro na extração: $e');
    }
  }

  /// Calcula a região na imagem original baseado na transformação
  (double, double, double)? _calculateImageRegion({
    required ui.Offset viewportCenter,
    required double scale,
    required ui.Offset offset,
    required ui.Size viewportSize,
    required ui.Size imageSize,
  }) {
    // Calcular como a imagem é exibida no viewport (fit contain)
    final imageAspect = imageSize.width / imageSize.height;
    final viewportAspect = viewportSize.width / viewportSize.height;

    double displayWidth, displayHeight;
    double displayOffsetX = 0, displayOffsetY = 0;

    if (imageAspect > viewportAspect) {
      // Imagem mais larga - ajustar pela largura
      displayWidth = viewportSize.width;
      displayHeight = viewportSize.width / imageAspect;
      displayOffsetY = (viewportSize.height - displayHeight) / 2;
    } else {
      // Imagem mais alta - ajustar pela altura
      displayHeight = viewportSize.height;
      displayWidth = viewportSize.height * imageAspect;
      displayOffsetX = (viewportSize.width - displayWidth) / 2;
    }

    // Centro do viewport em coordenadas absolutas
    final centerScreenX = viewportSize.width / 2;
    final centerScreenY = viewportSize.height / 2;

    // Converter para coordenadas da imagem considerando zoom e pan
    // A transformação do InteractiveViewer é: scale * point + offset
    // Para inverter: (point - offset) / scale

    // Ponto no espaço da imagem exibida (antes do zoom/pan)
    final imageDisplayX = (centerScreenX - offset.dx) / scale;
    final imageDisplayY = (centerScreenY - offset.dy) / scale;

    // Converter para coordenadas relativas na imagem exibida
    final relX = (imageDisplayX - displayOffsetX) / displayWidth;
    final relY = (imageDisplayY - displayOffsetY) / displayHeight;

    // Verificar se está dentro da imagem
    if (relX < 0 || relX > 1 || relY < 0 || relY > 1) {
      return null;
    }

    // Converter para coordenadas da imagem original
    final imageX = relX * imageSize.width;
    final imageY = relY * imageSize.height;

    // Tamanho da região em pixels da imagem
    // 80dp no viewport com zoom equivale a 80dp/zoom pixels na imagem
    final regionInViewport = selectionSizeDp;
    final regionInImageDisplay = regionInViewport / scale;
    final regionScale = imageSize.width / displayWidth;
    final regionSize = regionInImageDisplay * regionScale;

    return (imageX, imageY, regionSize);
  }

  /// Extrai os pixels de uma região retangular da imagem
  List<HSVValue> _extractRegionPixels({
    required ByteData byteData,
    required int imageWidth,
    required int imageHeight,
    required int centerX,
    required int centerY,
    required int regionSize,
  }) {
    final pixels = <HSVValue>[];
    final halfSize = regionSize ~/ 2;

    final x1 = (centerX - halfSize).clamp(0, imageWidth - 1);
    final y1 = (centerY - halfSize).clamp(0, imageHeight - 1);
    final x2 = (centerX + halfSize).clamp(0, imageWidth - 1);
    final y2 = (centerY + halfSize).clamp(0, imageHeight - 1);

    for (var y = y1; y <= y2; y++) {
      for (var x = x1; x <= x2; x++) {
        final pixelIndex = (y * imageWidth + x) * 4;
        if (pixelIndex + 3 < byteData.lengthInBytes) {
          final r = byteData.getUint8(pixelIndex);
          final g = byteData.getUint8(pixelIndex + 1);
          final b = byteData.getUint8(pixelIndex + 2);
          pixels.add(_rgbToHsv(r, g, b));
        }
      }
    }

    return pixels;
  }

  /// Calcula a média HSV de uma lista de pixels usando média circular para Hue
  HSVValue _calculateAverageHSV(List<HSVValue> pixels) {
    if (pixels.isEmpty) return const HSVValue(h: 0, s: 0, v: 0);

    double sinSum = 0, cosSum = 0;
    double sSum = 0, vSum = 0;

    for (final pixel in pixels) {
      final hRad = pixel.h * (math.pi / 180);
      sinSum += math.sin(hRad);
      cosSum += math.cos(hRad);
      sSum += pixel.s;
      vSum += pixel.v;
    }

    final avgH = math.atan2(sinSum, cosSum) * (180 / math.pi);
    final normalizedH = avgH < 0 ? avgH + 360 : avgH;

    return HSVValue(
      h: normalizedH,
      s: sSum / pixels.length,
      v: vSum / pixels.length,
    );
  }

  /// Compensa condições de iluminação (AC6)
  ///
  /// - Sombra (V < 40%): aumenta brilho em 20%
  /// - Superexposição (V > 90% e S < 20%): aumenta saturação em 15%
  /// - Hue é sempre preservado
  HSVValue _compensateIllumination(HSVValue original) {
    var h = original.h;
    var s = original.s;
    var v = original.v;

    // Sombra: V < 40% -> aumentar brilho
    if (v < 0.40) {
      v = (v + 0.20).clamp(0.0, 1.0);
    }

    // Superexposição: V > 90% E S < 20% -> aumentar saturação
    if (v > 0.90 && s < 0.20) {
      s = (s + 0.15).clamp(0.0, 1.0);
    }

    return HSVValue(h: h, s: s, v: v);
  }

  /// Detecta se a cor é acromática (preto/branco/cinza)
  ///
  /// Critérios AC9:
  /// - Preto: V < 20%
  /// - Branco: V > 85% AND S < 15%
  /// - Cinza: S < 15% AND 20% <= V <= 85%
  bool _isAchromaticColor(HSVValue color) {
    // Preto
    if (color.v < 0.20) return true;

    // Branco
    if (color.v > 0.85 && color.s < 0.15) return true;

    // Cinza
    if (color.s < 0.15 && color.v >= 0.20 && color.v <= 0.85) return true;

    return false;
  }

  /// Converte RGB para HSV
  HSVValue _rgbToHsv(int r, int g, int b) {
    final rf = r / 255;
    final gf = g / 255;
    final bf = b / 255;

    final maxVal = [rf, gf, bf].reduce(math.max);
    final minVal = [rf, gf, bf].reduce(math.min);
    final delta = maxVal - minVal;

    double h = 0;
    if (delta != 0) {
      if (maxVal == rf) {
        h = 60 * (((gf - bf) / delta) % 6);
      } else if (maxVal == gf) {
        h = 60 * (((bf - rf) / delta) + 2);
      } else {
        h = 60 * (((rf - gf) / delta) + 4);
      }
    }
    if (h < 0) h += 360;

    final s = maxVal == 0 ? 0.0 : delta / maxVal;
    final v = maxVal;

    return HSVValue(h: h, s: s, v: v);
  }

  /// Converte HSV para RGB
  (int, int, int) _hsvToRgb(HSVValue hsv) {
    final h = hsv.h;
    final s = hsv.s;
    final v = hsv.v;

    final c = v * s;
    final x = c * (1 - ((h / 60) % 2 - 1).abs());
    final m = v - c;

    double r1, g1, b1;
    if (h < 60) {
      r1 = c;
      g1 = x;
      b1 = 0;
    } else if (h < 120) {
      r1 = x;
      g1 = c;
      b1 = 0;
    } else if (h < 180) {
      r1 = 0;
      g1 = c;
      b1 = x;
    } else if (h < 240) {
      r1 = 0;
      g1 = x;
      b1 = c;
    } else if (h < 300) {
      r1 = x;
      g1 = 0;
      b1 = c;
    } else {
      r1 = c;
      g1 = 0;
      b1 = x;
    }

    return (
      ((r1 + m) * 255).round().clamp(0, 255),
      ((g1 + m) * 255).round().clamp(0, 255),
      ((b1 + m) * 255).round().clamp(0, 255),
    );
  }

  /// Gera ID único para a cor
  String _generateId() => DateTime.now().microsecondsSinceEpoch.toString();
}
