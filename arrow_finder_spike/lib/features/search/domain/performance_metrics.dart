/// Métricas de performance coletadas durante a busca
class PerformanceMetrics {
  /// FPS médio de processamento
  final double averageFps;

  /// Tempo do último processamento em ms
  final int lastProcessingTimeMs;

  /// Total de frames processados
  final int frameCount;

  /// Luminância média do último frame (0-255)
  /// Usado para indicador de condições de luz
  final double? averageLuminance;

  const PerformanceMetrics({
    required this.averageFps,
    required this.lastProcessingTimeMs,
    required this.frameCount,
    this.averageLuminance,
  });

  /// Processamento está lento (< 10 FPS)
  bool get isSlowProcessing => averageFps < 10;

  /// Condições de luz ruins (escuro)
  bool get isLowLight => (averageLuminance ?? 128) < 50;

  /// Condições de luz ruins (superexposto)
  bool get isOverexposed => (averageLuminance ?? 128) > 220;

  /// Condições de luz OK
  bool get isGoodLight => !isLowLight && !isOverexposed;

  /// FPS está na faixa aceitável (>= 15)
  bool get isFpsAcceptable => averageFps >= 15;

  /// FPS está na faixa de warning (10-14)
  bool get isFpsWarning => averageFps >= 10 && averageFps < 15;

  /// Cria cópia com campos atualizados
  PerformanceMetrics copyWith({
    double? averageFps,
    int? lastProcessingTimeMs,
    int? frameCount,
    double? averageLuminance,
  }) {
    return PerformanceMetrics(
      averageFps: averageFps ?? this.averageFps,
      lastProcessingTimeMs: lastProcessingTimeMs ?? this.lastProcessingTimeMs,
      frameCount: frameCount ?? this.frameCount,
      averageLuminance: averageLuminance ?? this.averageLuminance,
    );
  }

  /// Métricas iniciais (zeradas)
  static const initial = PerformanceMetrics(
    averageFps: 0,
    lastProcessingTimeMs: 0,
    frameCount: 0,
    averageLuminance: null,
  );
}
