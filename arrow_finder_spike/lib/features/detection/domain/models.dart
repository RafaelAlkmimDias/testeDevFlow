class TargetHSVColor {
  final double h; // 0-360
  final double s; // 0-1
  final double v; // 0-1

  const TargetHSVColor({
    required this.h,
    required this.s,
    required this.v,
  });

  Map<String, dynamic> toJson() => {
        'h': h,
        's': s,
        'v': v,
      };

  factory TargetHSVColor.fromJson(Map<String, dynamic> json) => TargetHSVColor(
        h: (json['h'] as num).toDouble(),
        s: (json['s'] as num).toDouble(),
        v: (json['v'] as num).toDouble(),
      );
}

class ColorProfile {
  final String name;
  final List<TargetHSVColor> colors;
  final double sensitivity;

  const ColorProfile({
    required this.name,
    required this.colors,
    this.sensitivity = 0.5,
  });

  Map<String, dynamic> toJson() => {
        'name': name,
        'colors': colors.map((c) => c.toJson()).toList(),
        'sensitivity': sensitivity,
      };
}

class DetectedRegion {
  final int x;
  final int y;
  final int width;
  final int height;
  final double confidence;
  final int matchedColorIndex;

  const DetectedRegion({
    required this.x,
    required this.y,
    required this.width,
    required this.height,
    required this.confidence,
    required this.matchedColorIndex,
  });

  factory DetectedRegion.fromJson(Map<String, dynamic> json) => DetectedRegion(
        x: json['x'] as int,
        y: json['y'] as int,
        width: json['width'] as int,
        height: json['height'] as int,
        confidence: (json['confidence'] as num).toDouble(),
        matchedColorIndex: json['matchedColorIndex'] as int,
      );
}

class DetectionResult {
  final List<DetectedRegion> regions;
  final int processingTimeMs;
  final int timestamp;
  final int? frameWidth;
  final int? frameHeight;

  const DetectionResult({
    required this.regions,
    required this.processingTimeMs,
    required this.timestamp,
    this.frameWidth,
    this.frameHeight,
  });

  factory DetectionResult.fromJson(Map<String, dynamic> json) {
    final regionsJson = json['regions'] as List<dynamic>;
    return DetectionResult(
      regions: regionsJson
          .map((r) => DetectedRegion.fromJson(Map<String, dynamic>.from(r)))
          .toList(),
      processingTimeMs: json['processingTimeMs'] as int,
      timestamp: json['timestamp'] as int,
      frameWidth: json['frameWidth'] as int?,
      frameHeight: json['frameHeight'] as int?,
    );
  }

  double get fps => processingTimeMs > 0 ? 1000 / processingTimeMs : 0;
}
