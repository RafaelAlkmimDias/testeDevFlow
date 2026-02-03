import 'dart:async';
import 'package:flutter/services.dart';
import 'native_detector.dart';
import '../domain/models.dart';

class NativeDetectorImpl implements NativeDetector {
  static const _methodChannel = MethodChannel('arrowfinder/detection');
  static const _eventChannel = EventChannel('arrowfinder/detection/results');

  StreamSubscription? _subscription;
  final _resultController = StreamController<DetectionResult>.broadcast();

  @override
  Stream<DetectionResult> get results => _resultController.stream;

  @override
  Future<void> startDetection(ColorProfile profile) async {
    // Send configuration via method channel
    await _methodChannel.invokeMethod('start', {
      'colors': profile.colors.map((c) => c.toJson()).toList(),
      'sensitivity': profile.sensitivity,
    });

    // Listen to results via event channel
    _subscription = _eventChannel
        .receiveBroadcastStream()
        .map((data) => DetectionResult.fromJson(Map<String, dynamic>.from(data)))
        .listen(
          _resultController.add,
          onError: _resultController.addError,
        );
  }

  @override
  Future<void> stopDetection() async {
    await _subscription?.cancel();
    _subscription = null;
    await _methodChannel.invokeMethod('stop');
  }

  @override
  Future<void> updateSensitivity(double value) async {
    await _methodChannel.invokeMethod('setSensitivity', {'value': value});
  }

  @override
  void dispose() {
    stopDetection();
    _resultController.close();
  }
}
