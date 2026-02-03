import '../domain/models.dart';

abstract class NativeDetector {
  Stream<DetectionResult> get results;

  Future<void> startDetection(ColorProfile profile);
  Future<void> stopDetection();
  Future<void> updateSensitivity(double value);
  void dispose();
}
