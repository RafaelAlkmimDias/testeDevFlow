import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:vibration/vibration.dart';

import '../../detection/domain/models.dart' show DetectionResult;
import '../../profile/domain/models/profile_color.dart' show ColorProfile;
import '../domain/performance_metrics.dart';
import '../domain/search_mode_controller.dart';
import '../domain/search_state.dart';

/// Implementação do SearchModeController
///
/// Usa camera package para captura de frames e MethodChannel
/// para comunicação com detector nativo (conforme ADR-003).
class SearchModeControllerImpl implements SearchModeController {
  static const _methodChannel = MethodChannel('arrowfinder/detection');

  /// Intervalo mínimo entre processamento de frames (ms)
  /// ~20 FPS máximo para não sobrecarregar
  static const _minFrameInterval = 50;

  /// Debounce de vibração (ms) - não vibrar mais que 1x a cada 2s
  static const _vibrationDebounce = 2000;

  /// Duração da vibração (ms)
  static const _vibrationDuration = 100;

  /// Confiança mínima para trigger de vibração
  static const _minConfidenceForVibration = 0.70;

  /// Área mínima da região (% do frame) para trigger de vibração
  static const _minAreaForVibration = 0.10;

  /// Número de samples para calcular FPS médio
  static const _fpsSampleSize = 30;

  // State
  final _stateNotifier = ValueNotifier<SearchState>(SearchState.idle);
  ColorProfile? _activeProfile;
  double _sensitivity = 0.5;

  // Camera
  CameraController? _cameraController;
  List<CameraDescription> _cameras = [];

  // Processing
  bool _isProcessingFrame = false;
  int _lastFrameTime = 0;
  int _lastVibrationTime = 0;
  final List<int> _processingTimes = [];

  // Streams
  final _detectionController = StreamController<DetectionResult>.broadcast();
  final _metricsController = StreamController<PerformanceMetrics>.broadcast();

  // Vibration capability
  bool? _hasVibrator;

  @override
  SearchState get state => _stateNotifier.value;

  @override
  ValueNotifier<SearchState> get stateNotifier => _stateNotifier;

  @override
  CameraController? get cameraController => _cameraController;

  @override
  Stream<DetectionResult> get detectionResults => _detectionController.stream;

  @override
  Stream<PerformanceMetrics> get performanceMetrics => _metricsController.stream;

  @override
  ColorProfile? get activeProfile => _activeProfile;

  @override
  double get sensitivity => _sensitivity;

  @override
  Future<void> startSearch(ColorProfile profile) async {
    if (state != SearchState.idle) {
      debugPrint('SearchModeController: Cannot start - state is $state');
      return;
    }

    _stateNotifier.value = SearchState.starting;
    _activeProfile = profile;
    _processingTimes.clear();

    try {
      // 1. Check vibration capability
      _hasVibrator = await Vibration.hasVibrator();

      // 2. Get available cameras
      _cameras = await availableCameras();
      if (_cameras.isEmpty) {
        throw Exception('No cameras available');
      }

      // 3. Find back camera
      final backCamera = _cameras.firstWhere(
        (c) => c.lensDirection == CameraLensDirection.back,
        orElse: () => _cameras.first,
      );

      // 4. Initialize camera
      _cameraController = CameraController(
        backCamera,
        ResolutionPreset.medium,
        enableAudio: false,
        imageFormatGroup: ImageFormatGroup.yuv420,
      );

      await _cameraController!.initialize();

      // 5. Configure native detector with profile colors
      final colorsJson = profile.colors.map((c) => {
        'h': c.h,
        's': c.s,
        'v': c.v,
      }).toList();

      await _methodChannel.invokeMethod('configure', {
        'colors': colorsJson,
        'sensitivity': _sensitivity,
      });

      // 6. Start frame processing
      await _cameraController!.startImageStream(_processFrame);

      _stateNotifier.value = SearchState.active;
      debugPrint('SearchModeController: Search started with ${profile.colors.length} colors');
    } catch (e) {
      debugPrint('SearchModeController: Failed to start - $e');
      _stateNotifier.value = SearchState.idle;
      rethrow;
    }
  }

  @override
  Future<void> pauseSearch() async {
    if (!state.canPause) {
      debugPrint('SearchModeController: Cannot pause - state is $state');
      return;
    }

    try {
      await _cameraController?.stopImageStream();
      _stateNotifier.value = SearchState.paused;
      debugPrint('SearchModeController: Search paused');
    } catch (e) {
      debugPrint('SearchModeController: Failed to pause - $e');
    }
  }

  @override
  Future<void> resumeSearch() async {
    if (!state.canResume) {
      debugPrint('SearchModeController: Cannot resume - state is $state');
      return;
    }

    _stateNotifier.value = SearchState.resuming;

    try {
      await _cameraController?.startImageStream(_processFrame);
      _stateNotifier.value = SearchState.active;
      debugPrint('SearchModeController: Search resumed');
    } catch (e) {
      debugPrint('SearchModeController: Failed to resume - $e');
      _stateNotifier.value = SearchState.paused;
    }
  }

  @override
  Future<void> stopSearch({bool found = false}) async {
    if (!state.canStop && state != SearchState.idle) {
      debugPrint('SearchModeController: Cannot stop - state is $state');
      return;
    }

    _stateNotifier.value = SearchState.stopping;

    try {
      await _cameraController?.stopImageStream();
      await _cameraController?.dispose();
      _cameraController = null;

      // Log analytics event
      if (found) {
        debugPrint('SearchModeController: Arrow found! (analytics: arrow_found)');
        // TODO: Integrate with analytics service
      }
    } catch (e) {
      debugPrint('SearchModeController: Error during stop - $e');
    }

    _activeProfile = null;
    _processingTimes.clear();
    _stateNotifier.value = SearchState.idle;
    debugPrint('SearchModeController: Search stopped (found: $found)');
  }

  @override
  Future<void> updateSensitivity(double value) async {
    _sensitivity = value.clamp(0.0, 1.0);

    if (state == SearchState.active) {
      try {
        await _methodChannel.invokeMethod('setSensitivity', {'value': _sensitivity});
        debugPrint('SearchModeController: Sensitivity updated to $_sensitivity');
      } catch (e) {
        debugPrint('SearchModeController: Failed to update sensitivity - $e');
      }
    }
  }

  @override
  void dispose() {
    stopSearch();
    _detectionController.close();
    _metricsController.close();
    _stateNotifier.dispose();
  }

  /// Processa um frame da câmera
  void _processFrame(CameraImage image) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Throttle: skip se ainda processando ou muito cedo
    if (_isProcessingFrame || (now - _lastFrameTime) < _minFrameInterval) {
      return;
    }

    _isProcessingFrame = true;
    _lastFrameTime = now;

    try {
      final sensorOrientation =
          _cameraController?.description.sensorOrientation ?? 90;

      // Enviar frame para processamento nativo
      final result = await _methodChannel.invokeMethod('processFrame', {
        'width': image.width,
        'height': image.height,
        'yPlane': image.planes[0].bytes,
        'yRowStride': image.planes[0].bytesPerRow,
        'uPlane': image.planes[1].bytes,
        'vPlane': image.planes[2].bytes,
        'uvRowStride': image.planes[1].bytesPerRow,
        'uvPixelStride': image.planes[1].bytesPerPixel ?? 1,
        'sensorOrientation': sensorOrientation,
      });

      if (result != null) {
        final detectionResult = DetectionResult.fromJson(
          Map<String, dynamic>.from(result),
        );

        // Emitir resultado
        _detectionController.add(detectionResult);

        // Atualizar métricas
        _updateMetrics(detectionResult, image);

        // Verificar vibração
        _checkVibration(detectionResult);
      }
    } catch (e) {
      debugPrint('SearchModeController: Frame processing error - $e');
    }

    _isProcessingFrame = false;
  }

  /// Atualiza métricas de performance
  void _updateMetrics(DetectionResult result, CameraImage image) {
    _processingTimes.add(result.processingTimeMs);
    if (_processingTimes.length > _fpsSampleSize) {
      _processingTimes.removeAt(0);
    }

    final avgProcessingTime = _processingTimes.isNotEmpty
        ? _processingTimes.reduce((a, b) => a + b) / _processingTimes.length
        : 0.0;

    final avgFps = avgProcessingTime > 0 ? 1000 / avgProcessingTime : 0.0;

    // Calcular luminância média (aproximação rápida do plano Y)
    final yPlane = image.planes[0].bytes;
    double luminanceSum = 0;
    final sampleStep = (yPlane.length / 1000).ceil(); // Amostra de ~1000 pixels
    int sampleCount = 0;

    for (int i = 0; i < yPlane.length; i += sampleStep) {
      luminanceSum += yPlane[i];
      sampleCount++;
    }

    final avgLuminance = sampleCount > 0 ? luminanceSum / sampleCount : 128.0;

    final metrics = PerformanceMetrics(
      averageFps: avgFps,
      lastProcessingTimeMs: result.processingTimeMs,
      frameCount: _processingTimes.length,
      averageLuminance: avgLuminance,
    );

    _metricsController.add(metrics);
  }

  /// Verifica se deve vibrar baseado nas detecções
  void _checkVibration(DetectionResult result) async {
    if (_hasVibrator != true) return;

    final now = DateTime.now().millisecondsSinceEpoch;

    // Debounce: não vibrar se muito recente
    if (now - _lastVibrationTime < _vibrationDebounce) return;

    // Verificar se há região significativa
    final frameArea = (result.frameWidth ?? 1) * (result.frameHeight ?? 1);

    final hasSignificantRegion = result.regions.any((r) {
      final confidence = r.confidence >= _minConfidenceForVibration;
      final regionArea = r.width * r.height;
      final areaRatio = regionArea / frameArea;
      return confidence && areaRatio >= _minAreaForVibration;
    });

    if (hasSignificantRegion) {
      await Vibration.vibrate(duration: _vibrationDuration);
      _lastVibrationTime = now;
      debugPrint('SearchModeController: Vibration triggered');
    }
  }
}
