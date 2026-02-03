# Design Document: US-003 Detecção em Tempo Real

**Story:** US-003 - Detecção em Tempo Real
**Status:** Ready for Implementation
**Architect:** Architect Agent
**Date:** 2026-02-02
**Complexity:** 15 pontos (Android: 12 + iOS: 3)

---

## 1. Visão Geral

### 1.1 Objetivo

Implementar detecção de cores em tempo real para ajudar arqueiros a encontrar flechas perdidas. A câmera do dispositivo captura frames, processa para detectar cores específicas do perfil selecionado, e exibe overlays visuais sobre as regiões detectadas.

### 1.2 Requisitos de Performance

| Métrica | Target | Mínimo Aceitável |
|---------|--------|------------------|
| FPS de processamento | 20 | 15 |
| Tempo por frame | 50ms | 66ms |
| Latência total | 100ms | 200ms |
| RAM | 300MB | 500MB |
| Estabilidade | 60min | 30min sem crash |

### 1.3 Dispositivos de Referência

| Plataforma | Modelo | Processador | RAM |
|------------|--------|-------------|-----|
| Android | Xiaomi Redmi Note 8 | Snapdragon 665 | 4GB |
| iOS | iPhone XR | A12 Bionic | 3GB |

---

## 2. Arquitetura

### 2.1 Diagrama de Componentes

```
┌──────────────────────────────────────────────────────────────────────────┐
│                              FLUTTER                                      │
├──────────────────────────────────────────────────────────────────────────┤
│                                                                           │
│  ┌─────────────────────────────────────────────────────────────────────┐ │
│  │                        PRESENTATION LAYER                            │ │
│  │                                                                      │ │
│  │   ┌─────────────────┐    ┌───────────────────────────────────────┐  │ │
│  │   │   SearchScreen  │    │        SearchScreenWidgets            │  │ │
│  │   │                 │    │                                       │  │ │
│  │   │ - Camera preview│    │ - DetectionOverlay (CustomPainter)   │  │ │
│  │   │ - Controls      │    │ - SensitivitySlider                  │  │ │
│  │   │ - Status bar    │    │ - LightConditionIndicator            │  │ │
│  │   │ - FPS counter   │    │ - PauseResumeButton                  │  │ │
│  │   └────────┬────────┘    │ - FoundItButton                      │  │ │
│  │            │             └───────────────────────────────────────┘  │ │
│  └────────────┼─────────────────────────────────────────────────────────┘ │
│               │                                                           │
│  ┌────────────▼─────────────────────────────────────────────────────────┐ │
│  │                       APPLICATION LAYER                               │ │
│  │                                                                       │ │
│  │   ┌───────────────────────────────────────────────────────────────┐  │ │
│  │   │                  SearchModeController                          │  │ │
│  │   │                                                                │  │ │
│  │   │  - CameraController (from camera pkg)                         │  │ │
│  │   │  - Throttling logic (minFrameInterval: 50ms)                  │  │ │
│  │   │  - State management (SearchState enum)                        │  │ │
│  │   │  - Performance metrics collection                             │  │ │
│  │   │  - Background handling (WidgetsBindingObserver)               │  │ │
│  │   │  - Vibration feedback (debounced)                             │  │ │
│  │   │                                                                │  │ │
│  │   └─────────────────────────────┬─────────────────────────────────┘  │ │
│  └─────────────────────────────────┼─────────────────────────────────────┘ │
│                                    │                                      │
│  ┌─────────────────────────────────▼─────────────────────────────────────┐ │
│  │                          DATA LAYER                                    │ │
│  │                                                                        │ │
│  │   ┌────────────────────────────────────────────────────────────────┐  │ │
│  │   │                   NativeDetectorImpl                            │  │ │
│  │   │                                                                 │  │ │
│  │   │  MethodChannel: 'arrowfinder/detection'                        │  │ │
│  │   │                                                                 │  │ │
│  │   │  Methods:                                                       │  │ │
│  │   │    - configure(colors, sensitivity)                            │  │ │
│  │   │    - processFrame(yuvData, metadata) → DetectionResult         │  │ │
│  │   │    - setSensitivity(value)                                     │  │ │
│  │   │                                                                 │  │ │
│  │   └────────────────────────────────────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
│                                    │                                       │
├────────────────────────────────────┼───────────────────────────────────────┤
│                         PLATFORM CHANNEL                                   │
├────────────────────────────────────┼───────────────────────────────────────┤
│                                    │                                       │
│  ┌─────────────────────────────────▼─────────────────────────────────────┐ │
│  │                         NATIVE LAYER                                   │ │
│  │                                                                        │ │
│  │   ┌────────────────────────┐      ┌────────────────────────────────┐  │ │
│  │   │  Android (Kotlin)      │      │  iOS (Swift)                   │  │ │
│  │   │                        │      │                                │  │ │
│  │   │  DetectionPlugin.kt    │      │  DetectionPlugin.swift         │  │ │
│  │   │    ├─ configure()      │      │    ├─ configure()              │  │ │
│  │   │    ├─ processFrame()   │      │    ├─ processFrame()           │  │ │
│  │   │    └─ setSensitivity() │      │    └─ setSensitivity()         │  │ │
│  │   │                        │      │                                │  │ │
│  │   │  ColorDetector.kt      │      │  ColorDetector.swift           │  │ │
│  │   │    ├─ yuvToBitmap()    │      │    ├─ yuvToRgb()               │  │ │
│  │   │    ├─ rgbToHsv()       │      │    ├─ rgbToHsv()               │  │ │
│  │   │    ├─ isColorMatch()   │      │    ├─ isColorMatch()           │  │ │
│  │   │    └─ findRegions()    │      │    └─ findRegions()            │  │ │
│  │   │                        │      │                                │  │ │
│  │   └────────────────────────┘      └────────────────────────────────┘  │ │
│  └────────────────────────────────────────────────────────────────────────┘ │
│                                                                             │
└─────────────────────────────────────────────────────────────────────────────┘
```

### 2.2 Fluxo de Dados

```
┌──────────────────────────────────────────────────────────────────────────────┐
│                              DATA FLOW                                        │
├──────────────────────────────────────────────────────────────────────────────┤
│                                                                               │
│   1. CAPTURE                     2. THROTTLE                  3. SEND        │
│   ┌─────────────┐               ┌─────────────┐              ┌─────────────┐ │
│   │   Camera    │──YUV420───────│  Controller │───check──────│ Skip frame  │ │
│   │  Package    │    frame      │  Throttle   │  interval    │   if < 50ms │ │
│   │             │               │             │              │             │ │
│   │  ~30 FPS    │               │  50ms min   │              │ or if still │ │
│   │  captured   │               │  interval   │              │ processing  │ │
│   └─────────────┘               └─────────────┘              └──────┬──────┘ │
│                                                                      │        │
│   ╔══════════════════════════════════════════════════════════════════╧══════╗│
│   ║                        PLATFORM CHANNEL                                  ║│
│   ╚══════════════════════════════════════════════════════════════════════════╝│
│                                                                      │        │
│   4. CONVERT                     5. DETECT                   6. RETURN       │
│   ┌─────────────┐               ┌─────────────┐              ┌─────────────┐ │
│   │  YUV → RGB  │───────────────│   Color     │──────────────│  Detection  │ │
│   │             │    Bitmap     │  Matching   │   Regions    │   Result    │ │
│   │             │               │             │              │             │ │
│   │ 2x downsamp │               │ HSV compare │              │ [{x,y,w,h,  │ │
│   │ 720x480 →   │               │ per pixel   │              │   conf}]    │ │
│   │ 360x240     │               │             │              │             │ │
│   └─────────────┘               └─────────────┘              └──────┬──────┘ │
│                                                                      │        │
│   ╔══════════════════════════════════════════════════════════════════╧══════╗│
│   ║                        PLATFORM CHANNEL                                  ║│
│   ╚══════════════════════════════════════════════════════════════════════════╝│
│                                                                      │        │
│   7. UPDATE STATE                8. RENDER                   9. FEEDBACK     │
│   ┌─────────────┐               ┌─────────────┐              ┌─────────────┐ │
│   │  Update     │───────────────│   Custom    │──────────────│  Vibration  │ │
│   │  Metrics    │   setState    │   Painter   │   if conf    │   100ms     │ │
│   │             │               │             │   >= 70%     │             │ │
│   │ avgFps,     │               │ Draw rects  │   & area     │ 2s debounce │ │
│   │ procTime    │               │ + labels    │   >= 10%     │             │ │
│   └─────────────┘               └─────────────┘              └─────────────┘ │
│                                                                               │
└──────────────────────────────────────────────────────────────────────────────┘
```

---

## 3. Componentes

### 3.1 SearchScreen

**Responsabilidade:** Tela principal do modo busca.

**Localização:** `lib/features/search/presentation/search_screen.dart`

**Estrutura:**
```dart
class SearchScreen extends StatefulWidget {
  final ColorProfile profile;

  const SearchScreen({required this.profile});
}

class _SearchScreenState extends State<SearchScreen>
    with WidgetsBindingObserver {

  late SearchModeController _controller;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _controller = SearchModeControllerImpl();
    _controller.startSearch(widget.profile);
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // AC14: Background handling
    if (state == AppLifecycleState.paused) {
      _controller.pauseSearch();
    } else if (state == AppLifecycleState.resumed) {
      _controller.resumeSearch();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          // Camera preview (full screen)
          CameraPreview(_controller.cameraController),

          // Detection overlays
          StreamBuilder<DetectionResult>(
            stream: _controller.detectionResults,
            builder: (context, snapshot) {
              return CustomPaint(
                painter: DetectionOverlayPainter(
                  regions: snapshot.data?.regions ?? [],
                  // ... transform params
                ),
              );
            },
          ),

          // Status bar (top)
          _buildStatusBar(),

          // Controls (bottom)
          _buildControls(),
        ],
      ),
    );
  }
}
```

### 3.2 SearchModeController

**Responsabilidade:** Gerenciar estado e lógica do modo busca.

**Localização:** `lib/features/search/domain/search_mode_controller.dart`

**Interface:**
```dart
abstract class SearchModeController {
  /// Current state
  SearchState get state;
  ValueNotifier<SearchState> get stateNotifier;

  /// Camera controller for preview
  CameraController? get cameraController;

  /// Detection results stream
  Stream<DetectionResult> get detectionResults;

  /// Performance metrics stream
  Stream<PerformanceMetrics> get performanceMetrics;

  /// Active profile
  ColorProfile? get activeProfile;

  /// Start search with profile
  Future<void> startSearch(ColorProfile profile);

  /// Pause search (user-initiated or background)
  Future<void> pauseSearch();

  /// Resume search
  Future<void> resumeSearch();

  /// Stop search
  Future<void> stopSearch({bool found = false});

  /// Update sensitivity at runtime
  Future<void> updateSensitivity(double value);

  /// Cleanup
  void dispose();
}

enum SearchState {
  idle,
  starting,
  active,
  paused,
  resuming,
  stopping,
}
```

**Implementação (principais métodos):**
```dart
class SearchModeControllerImpl implements SearchModeController {
  static const _minFrameInterval = 50; // ms (~20 FPS max)
  static const _vibrationDebounce = 2000; // ms

  final _nativeDetector = NativeDetectorImpl();
  final _detectionController = StreamController<DetectionResult>.broadcast();
  final _metricsController = StreamController<PerformanceMetrics>.broadcast();

  CameraController? _camera;
  bool _isProcessingFrame = false;
  int _lastFrameTime = 0;
  int _lastVibrationTime = 0;
  List<int> _processingTimes = [];

  @override
  Future<void> startSearch(ColorProfile profile) async {
    stateNotifier.value = SearchState.starting;

    // 1. Initialize camera
    final cameras = await availableCameras();
    final backCamera = cameras.firstWhere(
      (c) => c.lensDirection == CameraLensDirection.back,
    );

    _camera = CameraController(
      backCamera,
      ResolutionPreset.medium,
      enableAudio: false,
      imageFormatGroup: ImageFormatGroup.yuv420,
    );

    await _camera!.initialize();

    // 2. Configure native detector
    await _nativeDetector.configure(profile);

    // 3. Start frame processing
    await _camera!.startImageStream(_processFrame);

    stateNotifier.value = SearchState.active;
  }

  void _processFrame(CameraImage image) async {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Throttle: skip if too soon or still processing
    if (_isProcessingFrame ||
        (now - _lastFrameTime) < _minFrameInterval) {
      return;
    }

    _isProcessingFrame = true;
    _lastFrameTime = now;

    try {
      // Process via native
      final result = await _nativeDetector.processFrame(image);

      if (result != null) {
        // Emit result
        _detectionController.add(result);

        // Update metrics
        _updateMetrics(result);

        // Vibration feedback (AC6)
        _checkVibration(result);
      }
    } catch (e) {
      debugPrint('Frame processing error: $e');
    }

    _isProcessingFrame = false;
  }

  void _checkVibration(DetectionResult result) {
    final now = DateTime.now().millisecondsSinceEpoch;

    // Check debounce
    if (now - _lastVibrationTime < _vibrationDebounce) return;

    // Find high-confidence, large region
    final significant = result.regions.where((r) {
      final confidence = r.confidence >= 0.70;
      final frameArea = result.frameWidth! * result.frameHeight!;
      final regionArea = r.width * r.height;
      final areaRatio = regionArea / frameArea;
      return confidence && areaRatio >= 0.10;
    });

    if (significant.isNotEmpty) {
      Vibration.vibrate(duration: 100);
      _lastVibrationTime = now;
    }
  }
}
```

### 3.3 DetectionOverlayPainter

**Responsabilidade:** Renderizar overlays visuais sobre detecções.

**Localização:** `lib/features/search/presentation/widgets/detection_overlay_painter.dart`

**Características:**
- Transformação de coordenadas (considera sensorOrientation)
- Cores por nível de confiança (verde/amarelo/sutil)
- Animação pulsante para overlays
- Label de confiança (%)

```dart
class DetectionOverlayPainter extends CustomPainter {
  final List<DetectedRegion> regions;
  final int frameWidth;
  final int frameHeight;
  final int sensorOrientation;
  final double animationValue; // 0-1 for pulse

  @override
  void paint(Canvas canvas, Size size) {
    for (final region in regions) {
      // 1. Transform coordinates based on sensorOrientation
      final rect = _transformRect(region, size);

      // 2. Choose color based on confidence
      final color = _getConfidenceColor(region.confidence);

      // 3. Draw pulsing border
      final strokeWidth = 2.0 + (animationValue * 2.0);
      final paint = Paint()
        ..color = color.withOpacity(0.8 + (animationValue * 0.2))
        ..style = PaintingStyle.stroke
        ..strokeWidth = strokeWidth;

      canvas.drawRRect(
        RRect.fromRectAndRadius(rect, Radius.circular(4)),
        paint,
      );

      // 4. Draw confidence label
      _drawLabel(canvas, rect, region.confidence);
    }
  }

  Color _getConfidenceColor(double confidence) {
    if (confidence >= 0.80) return Colors.green;
    if (confidence >= 0.50) return Colors.yellow;
    return Colors.white.withOpacity(0.5);
  }
}
```

### 3.4 iOS ColorDetector

**Responsabilidade:** Processamento de detecção no iOS.

**Localização:** `ios/Runner/Detection/ColorDetector.swift`

```swift
class ColorDetector {
    private var targetColors: [HSVColor] = []
    private var sensitivity: Float = 0.5

    private let processWidth = 160
    private let processHeight = 120

    func configure(colors: [HSVColor], sensitivity: Float) {
        self.targetColors = colors
        self.sensitivity = sensitivity
    }

    func setSensitivity(_ value: Float) {
        self.sensitivity = min(max(value, 0), 1)
    }

    func processFrame(
        yPlane: Data,
        uPlane: Data,
        vPlane: Data,
        width: Int,
        height: Int,
        yRowStride: Int,
        uvRowStride: Int,
        uvPixelStride: Int
    ) -> [DetectedRegion] {
        guard !targetColors.isEmpty else { return [] }

        // 1. Convert YUV to RGB bitmap with 2x downsampling
        let bitmap = yuvToRgb(
            yPlane: yPlane,
            uPlane: uPlane,
            vPlane: vPlane,
            width: width,
            height: height,
            yRowStride: yRowStride,
            uvRowStride: uvRowStride,
            uvPixelStride: uvPixelStride
        )

        // 2. Scale to process resolution
        let scaled = scaleBitmap(bitmap, toWidth: processWidth, height: processHeight)

        // 3. Create color mask
        let mask = createColorMask(scaled)

        // 4. Find connected regions
        let regions = findRegions(mask)

        // 5. Scale regions back to original frame size
        let scaleX = Float(width / 2) / Float(processWidth)
        let scaleY = Float(height / 2) / Float(processHeight)

        return regions.map { region in
            DetectedRegion(
                x: Int(Float(region.x) * scaleX),
                y: Int(Float(region.y) * scaleY),
                width: Int(Float(region.width) * scaleX),
                height: Int(Float(region.height) * scaleY),
                confidence: region.confidence,
                matchedColorIndex: 0
            )
        }.filter { $0.width > 10 && $0.height > 10 }
    }

    private func yuvToRgb(...) -> [UInt32] {
        // YUV420 to RGB conversion with 2x downsampling
        // Similar to Android implementation
    }

    private func rgbToHsv(r: UInt8, g: UInt8, b: UInt8) -> HSVColor {
        // RGB to HSV conversion
    }

    private func isColorMatch(hsv: HSVColor, target: HSVColor) -> Bool {
        let hueTolerance = 15 + (sensitivity * 30)
        let satTolerance = 0.2 + (sensitivity * 0.3)
        let valTolerance = 0.2 + (sensitivity * 0.3)

        let hueDiff = min(abs(hsv.h - target.h), 360 - abs(hsv.h - target.h))

        return hueDiff <= hueTolerance &&
               abs(hsv.s - target.s) <= satTolerance &&
               abs(hsv.v - target.v) <= valTolerance
    }

    private func findRegions(_ mask: [Bool]) -> [DetectedRegion] {
        // Flood-fill connected component labeling
        // Same algorithm as Android
    }
}
```

---

## 4. Estados e Transições

### 4.1 State Machine

```
                    ┌─────────────────────────────────────────────────┐
                    │                                                 │
                    ▼                                                 │
              ┌──────────┐                                           │
              │   IDLE   │◀──────────────────────────────────────────┤
              └────┬─────┘                                           │
                   │                                                 │
                   │ startSearch(profile)                            │
                   ▼                                                 │
              ┌──────────┐                                           │
              │ STARTING │                                           │
              └────┬─────┘                                           │
                   │                                                 │
                   │ camera initialized + configured                 │
                   ▼                                                 │
              ┌──────────┐        pauseSearch()         ┌──────────┐│
        ┌────▶│  ACTIVE  │─────────────────────────────▶│  PAUSED  ││
        │     └────┬─────┘                              └────┬─────┘│
        │          │                                         │      │
        │          │                                         │      │
        │          │ stopSearch()          resumeSearch()    │      │
        │          │                            │            │      │
        │          │                            ▼            │      │
        │          │                     ┌──────────┐        │      │
        │          │                     │ RESUMING │────────┘      │
        │          │                     └────┬─────┘               │
        │          │                          │                     │
        │          │ camera restarted         │                     │
        │          │◀─────────────────────────┘                     │
        │          │                                                │
        │          ▼                                                │
        │     ┌──────────┐                                         │
        │     │ STOPPING │─────────────────────────────────────────┘
        │     └──────────┘
        │
        └─── Frame processed (stays in ACTIVE)
```

### 4.2 Background Handling (AC14)

```dart
// In SearchScreen
@override
void didChangeAppLifecycleState(AppLifecycleState state) {
  switch (state) {
    case AppLifecycleState.paused:
    case AppLifecycleState.inactive:
      // App going to background
      if (_controller.state == SearchState.active) {
        _controller.pauseSearch();
        _wasActiveBeforeBackground = true;
      }
      break;

    case AppLifecycleState.resumed:
      // App returning to foreground
      if (_wasActiveBeforeBackground) {
        _showResumingIndicator();
        _controller.resumeSearch();
        _wasActiveBeforeBackground = false;
      }
      break;

    default:
      break;
  }
}
```

---

## 5. Indicadores de UI

### 5.1 Indicador de Luz (AC12)

**Posição:** Canto superior esquerdo

**Condições:**
| Luminância | Indicador | Cor |
|------------|-----------|-----|
| < 50 | "Pouca luz" | Amarelo |
| 50-220 | (nenhum) | - |
| > 220 | "Muita luz" | Laranja |

**Após 5s:** Mostrar dica "Tente ajustar o ângulo"

### 5.2 Indicador de Performance (AC11)

**Posição:** Canto superior direito (debug) ou canto inferior esquerdo (produção)

**Condições:**
| FPS | Ação |
|-----|------|
| >= 15 | Verde, apenas número |
| 10-14 | Amarelo, número |
| < 10 (5s) | Vermelho, mostrar "Processamento lento" |

### 5.3 Indicador de Detecção

**Posição:** Sobre a região detectada

**Elementos:**
- Borda colorida pulsante
- Label de confiança (ex: "87%")
- Cor por confiança (verde/amarelo/sutil)

---

## 6. Tratamento de Erros

### 6.1 Erros de Câmera

| Erro | Tratamento |
|------|------------|
| Permissão negada | Mostrar dialog solicitando permissão |
| Câmera ocupada | Mostrar "Câmera em uso por outro app" |
| Câmera não disponível | Mostrar "Câmera não disponível" |
| Inicialização falha | Tentar reiniciar, se falhar mostrar erro |

### 6.2 Erros de Processamento

| Erro | Tratamento |
|------|------------|
| Native exception | Log + continuar (skip frame) |
| Memory pressure | Reduzir resolução para 320x240 |
| Timeout (>500ms) | Skip frame, mostrar warning |

---

## 7. Métricas e Analytics

### 7.1 Eventos

| Evento | Quando | Dados |
|--------|--------|-------|
| `search_started` | Inicia busca | profileId, colorCount |
| `search_paused` | Pausa busca | duration, frameCount |
| `search_resumed` | Retoma busca | pauseDuration |
| `arrow_found` | Toca "Encontrei!" | duration, detectionCount |
| `search_cancelled` | Cancela busca | duration, frameCount |
| `low_fps_warning` | FPS < 10 por 5s | avgFps, device |

### 7.2 Métricas Coletadas

```dart
class SearchSessionMetrics {
  final DateTime startTime;
  final Duration totalDuration;
  final int frameCount;
  final double avgFps;
  final double avgProcessingTimeMs;
  final int detectionCount;
  final int highConfidenceDetections;
  final bool found;
  final String? cancelReason;
}
```

---

## 8. Dependências

### 8.1 Flutter Packages

| Package | Versão | Propósito |
|---------|--------|-----------|
| camera | ^0.10.0 | Captura de frames |
| permission_handler | ^11.0.0 | Permissões |
| vibration | ^1.8.0 | Feedback tátil |

### 8.2 Código Nativo Existente

| Arquivo | Plataforma | Status |
|---------|------------|--------|
| DetectionPlugin.kt | Android | Implementado |
| ColorDetector.kt | Android | Implementado |
| DetectionPlugin.swift | iOS | **A implementar** |
| ColorDetector.swift | iOS | **A implementar** |

---

## 9. Plano de Implementação

### 9.1 Fase 1: Android (12 pontos)

| Task | Esforço | Dependência |
|------|---------|-------------|
| Criar SearchModeController | 3 pts | - |
| Criar SearchScreen | 3 pts | SearchModeController |
| Criar DetectionOverlayPainter com animação | 2 pts | SearchScreen |
| Integrar vibration feedback | 1 pt | SearchModeController |
| Implementar background handling | 1 pt | SearchScreen |
| Adicionar indicadores de luz/performance | 1 pt | SearchScreen |
| Testes e ajustes de performance | 1 pt | Todos |

### 9.2 Fase 2: iOS (3 pontos)

| Task | Esforço | Dependência |
|------|---------|-------------|
| Criar ColorDetector.swift | 2 pts | - |
| Criar DetectionPlugin.swift | 1 pt | ColorDetector.swift |

---

## 10. Checklist de Validação

### 10.1 Performance

- [ ] FPS >= 15 no Xiaomi Redmi Note 8
- [ ] Tempo/frame <= 66ms
- [ ] RAM <= 500MB
- [ ] Sem memory leaks em 30min

### 10.2 Funcional

- [ ] Detecção funciona para laranja, vermelho, amarelo
- [ ] Overlay alinha corretamente com objetos
- [ ] Rotação de dispositivo funciona
- [ ] Background pause/resume funciona
- [ ] Vibração funciona (com debounce)
- [ ] Indicadores de luz funcionam

### 10.3 UX

- [ ] Controles acessíveis durante busca
- [ ] Feedback visual claro para detecções
- [ ] Estados de carregamento visíveis
- [ ] Erros tratados graciosamente

---

## 11. Related Documents

- **ADR-001:** Abordagem de Processamento de Imagem
- **ADR-002:** Arquitetura de Detecção em Tempo Real
- **ADR-003:** Camera Stream Architecture (Flutter-Controlled)
- **US-003:** User Story - Detecção em Tempo Real

---

*Design document criado pelo Architect Agent*
