import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:camera/camera.dart';
import 'package:permission_handler/permission_handler.dart';

import 'app/app.dart';
import 'core/storage/shared_prefs_storage.dart';
import 'core/storage/storage_service.dart';
import 'features/detection/domain/models.dart';
import 'features/onboarding/data/onboarding_repository.dart';
import 'features/profile/data/profile_repository.dart';
import 'features/profile/data/profile_repository_impl.dart';
import 'features/profile/presentation/home/home_screen.dart';

List<CameraDescription> _cameras = [];
late StorageService _storage;
late OnboardingRepository _onboardingRepository;
late ProfileRepository _profileRepository;

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Inicializar storage
  _storage = await SharedPrefsStorage.create();
  _onboardingRepository = OnboardingRepository(_storage);
  _profileRepository = ProfileRepositoryImpl(_storage);

  // Verificar se deve mostrar onboarding
  final showOnboarding = !await _onboardingRepository.isOnboardingCompleted();

  // Inicializar câmeras
  _cameras = await availableCameras();

  runApp(
    ArrowFinderApp(
      showOnboarding: showOnboarding,
      onOnboardingComplete: () async {
        await _onboardingRepository.completeOnboarding();
      },
      homeScreen: HomeScreen(repository: _profileRepository),
    ),
  );
}

class DetectionTestScreen extends StatefulWidget {
  const DetectionTestScreen({super.key});

  @override
  State<DetectionTestScreen> createState() => _DetectionTestScreenState();
}

class _DetectionTestScreenState extends State<DetectionTestScreen> {
  static const _methodChannel = MethodChannel('arrowfinder/detection');

  CameraController? _cameraController;

  bool _isDetecting = false;
  bool _hasPermission = false;
  bool _cameraInitialized = false;
  bool _isProcessingFrame = false;
  double _sensitivity = 0.5;

  DetectionResult? _lastResult;
  final List<int> _processingTimes = [];
  double _avgFps = 0;
  int _lastFrameTime = 0;
  final int _minFrameInterval = 50; // ~20 FPS for processing

  final _testProfile = ColorProfile(
    name: 'Test Orange',
    colors: [
      TargetHSVColor(h: 30, s: 0.9, v: 0.9),
      TargetHSVColor(h: 0, s: 0.9, v: 0.9),
      TargetHSVColor(h: 60, s: 0.9, v: 0.9),
    ],
    sensitivity: 0.5,
  );

  @override
  void initState() {
    super.initState();
    _checkPermission();
  }

  Future<void> _checkPermission() async {
    final status = await Permission.camera.request();
    setState(() {
      _hasPermission = status.isGranted;
    });
    if (_hasPermission) {
      await _initializeCamera();
    }
  }

  Future<void> _initializeCamera() async {
    if (_cameras.isEmpty) return;

    final backCamera = _cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
      orElse: () => _cameras.first,
    );

    _cameraController = CameraController(
      backCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    try {
      await _cameraController!.initialize();
      setState(() {
        _cameraInitialized = true;
      });
    } catch (e) {
      debugPrint('Camera init error: $e');
    }
  }

  void _startDetection() async {
    if (!_hasPermission || !_cameraInitialized) {
      await _checkPermission();
      return;
    }

    // Configure detector
    await _methodChannel.invokeMethod('configure', {
      'colors': _testProfile.colors.map((c) => c.toJson()).toList(),
      'sensitivity': _sensitivity,
    });

    setState(() {
      _isDetecting = true;
      _processingTimes.clear();
    });

    // Start processing camera frames
    await _cameraController!.startImageStream(_processFrame);
  }

  void _processFrame(CameraImage image) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Skip if processing or too soon
    if (_isProcessingFrame || (now - _lastFrameTime) < _minFrameInterval) {
      return;
    }

    _isProcessingFrame = true;
    _lastFrameTime = now;

    try {
      // Get sensor orientation for coordinate transformation
      final sensorOrientation =
          _cameraController?.description.sensorOrientation ?? 90;

      // Send frame data to native for processing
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

      if (result != null && mounted) {
        final detectionResult =
            DetectionResult.fromJson(Map<String, dynamic>.from(result));

        setState(() {
          _lastResult = detectionResult;
          _processingTimes.add(detectionResult.processingTimeMs);
          if (_processingTimes.length > 30) {
            _processingTimes.removeAt(0);
          }
          _avgFps = _processingTimes.isNotEmpty
              ? 1000 /
                  (_processingTimes.reduce((a, b) => a + b) /
                      _processingTimes.length)
              : 0;
        });
      }
    } catch (e) {
      debugPrint('Processing error: $e');
    }

    _isProcessingFrame = false;
  }

  void _stopDetection() async {
    await _cameraController?.stopImageStream();
    setState(() {
      _isDetecting = false;
    });
  }

  void _updateSensitivity(double value) async {
    setState(() {
      _sensitivity = value;
    });
    if (_isDetecting) {
      await _methodChannel.invokeMethod('setSensitivity', {'value': value});
    }
  }

  @override
  void dispose() {
    _cameraController?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Arrow Finder - Detecção'),
        backgroundColor: Theme.of(context).colorScheme.inversePrimary,
      ),
      body: Column(
        children: [
          Expanded(
            flex: 3,
            child: _buildCameraPreview(),
          ),
          Expanded(
            flex: 2,
            child: _buildControlsPanel(),
          ),
        ],
      ),
    );
  }

  Widget _buildCameraPreview() {
    if (!_hasPermission) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: Text(
            'Permissão de câmera necessária',
            style: TextStyle(color: Colors.white),
          ),
        ),
      );
    }

    if (!_cameraInitialized || _cameraController == null) {
      return Container(
        color: Colors.black,
        child: const Center(
          child: CircularProgressIndicator(color: Colors.white),
        ),
      );
    }

    final previewSize = _cameraController!.value.previewSize;
    final frameWidth =
        _lastResult?.frameWidth ?? previewSize?.width.toInt() ?? 640;
    final frameHeight =
        _lastResult?.frameHeight ?? previewSize?.height.toInt() ?? 480;
    final sensorOrientation = _cameraController!.description.sensorOrientation;

    return Container(
      color: Colors.black,
      child: Stack(
        fit: StackFit.expand,
        children: [
          Center(
            child: AspectRatio(
              aspectRatio: _cameraController!.value.aspectRatio,
              child: CameraPreview(_cameraController!),
            ),
          ),
          if (_isDetecting && _lastResult != null)
            Center(
              child: AspectRatio(
                aspectRatio: _cameraController!.value.aspectRatio,
                child: CustomPaint(
                  painter: DetectionOverlayPainter(
                    regions: _lastResult!.regions,
                    frameWidth: frameWidth,
                    frameHeight: frameHeight,
                    sensorOrientation: sensorOrientation,
                  ),
                ),
              ),
            ),
          Positioned(
            top: 8,
            left: 8,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: Colors.black54,
                borderRadius: BorderRadius.circular(4),
              ),
              child: Text(
                '${_avgFps.toStringAsFixed(1)} FPS',
                style: const TextStyle(color: Colors.white, fontSize: 12),
              ),
            ),
          ),
          if (_isDetecting)
            Positioned(
              top: 8,
              right: 8,
              child: Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: (_lastResult?.regions.isNotEmpty ?? false)
                      ? const Color(0xB34CAF50)
                      : const Color(0xB3F44336),
                  borderRadius: BorderRadius.circular(4),
                ),
                child: Text(
                  '${_lastResult?.regions.length ?? 0} detectados',
                  style: const TextStyle(color: Colors.white, fontSize: 12),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildControlsPanel() {
    return SingleChildScrollView(
      padding: const EdgeInsets.all(12.0),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              Icon(
                _hasPermission ? Icons.check_circle : Icons.cancel,
                color: _hasPermission ? Colors.green : Colors.red,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                'Camera: ${_hasPermission ? "OK" : "Negada"}',
                style: const TextStyle(fontSize: 12),
              ),
              const SizedBox(width: 16),
              Icon(
                _isDetecting ? Icons.check_circle : Icons.cancel,
                color: _isDetecting ? Colors.green : Colors.grey,
                size: 16,
              ),
              const SizedBox(width: 4),
              Text(
                'Detecção: ${_isDetecting ? "Ativa" : "Parada"}',
                style: const TextStyle(fontSize: 12),
              ),
            ],
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              const Text('Sensibilidade:', style: TextStyle(fontSize: 12)),
              Expanded(
                child: Slider(
                  value: _sensitivity,
                  onChanged: _updateSensitivity,
                  min: 0.1,
                  max: 1.0,
                ),
              ),
              Text(
                '${(_sensitivity * 100).toInt()}%',
                style:
                    const TextStyle(fontSize: 12, fontWeight: FontWeight.bold),
              ),
            ],
          ),
          Wrap(
            spacing: 8,
            runSpacing: 4,
            children: const [
              _ColorChip(color: Colors.orange, label: 'Laranja'),
              _ColorChip(color: Colors.red, label: 'Vermelho'),
              _ColorChip(color: Colors.yellow, label: 'Amarelo'),
            ],
          ),
          const SizedBox(height: 12),
          SizedBox(
            height: 48,
            child: ElevatedButton.icon(
              onPressed: _hasPermission && _cameraInitialized
                  ? (_isDetecting ? _stopDetection : _startDetection)
                  : _checkPermission,
              icon: Icon(_isDetecting ? Icons.stop : Icons.play_arrow),
              label: Text(
                _hasPermission
                    ? (_isDetecting ? 'Parar' : 'Iniciar Detecção')
                    : 'Solicitar Permissão',
                style: const TextStyle(fontSize: 16),
              ),
              style: ElevatedButton.styleFrom(
                backgroundColor: _isDetecting ? Colors.red : Colors.green,
                foregroundColor: Colors.white,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class DetectionOverlayPainter extends CustomPainter {
  final List<DetectedRegion> regions;
  final int frameWidth;
  final int frameHeight;
  final int sensorOrientation;

  DetectionOverlayPainter({
    required this.regions,
    required this.frameWidth,
    required this.frameHeight,
    required this.sensorOrientation,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()
      ..color = Colors.green
      ..style = PaintingStyle.stroke
      ..strokeWidth = 3.0;

    for (final region in regions) {
      double x, y, w, h;

      if (sensorOrientation == 90) {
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
      } else {
        final scaleX = size.width / frameWidth;
        final scaleY = size.height / frameHeight;
        x = region.x * scaleX;
        y = region.y * scaleY;
        w = region.width * scaleX;
        h = region.height * scaleY;
      }

      final rect = Rect.fromLTWH(x, y, w, h);
      canvas.drawRect(rect, paint);

      final textPainter = TextPainter(
        text: TextSpan(
          text: '${(region.confidence * 100).toInt()}%',
          style: const TextStyle(
            color: Colors.green,
            fontSize: 12,
            fontWeight: FontWeight.bold,
            backgroundColor: Colors.black54,
          ),
        ),
        textDirection: TextDirection.ltr,
      );
      textPainter.layout();
      textPainter.paint(canvas, Offset(rect.left, rect.top - 16));
    }
  }

  @override
  bool shouldRepaint(covariant DetectionOverlayPainter oldDelegate) {
    return oldDelegate.regions != regions ||
        oldDelegate.sensorOrientation != sensorOrientation;
  }
}

class _ColorChip extends StatelessWidget {
  final Color color;
  final String label;

  const _ColorChip({required this.color, required this.label});

  @override
  Widget build(BuildContext context) {
    return Chip(
      avatar: CircleAvatar(backgroundColor: color, radius: 10),
      label: Text(label, style: const TextStyle(fontSize: 11)),
      visualDensity: VisualDensity.compact,
      padding: EdgeInsets.zero,
    );
  }
}
