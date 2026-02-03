# ADR-002: Arquitetura de Detecção em Tempo Real

**Status:** Accepted ✅ (Parcialmente Superseded por ADR-003)
**Decision Date:** 2026-01-15
**Decided by:** Architect Agent
**Technical Story:** US-003 Detecção em Tempo Real

> **Nota:** A decisão de usar EventChannel para streaming foi superseded pelo ADR-003, que adota MethodChannel com câmera controlada pelo Flutter. A arquitetura geral descrita neste ADR permanece válida.

---

## Context

Precisamos definir como o Flutter se comunica com o código nativo de detecção e como os resultados são transmitidos de volta para a UI.

Requisitos:
- **Latência <200ms** entre captura e overlay
- **>15 FPS** de processamento
- **Memória <500MB** de consumo
- **Estabilidade** - sem crashes ou memory leaks

A comunicação Flutter ↔ Nativo pode ser feita via:
1. Method Channel (request/response)
2. Event Channel (stream)
3. Platform Views (embed native view)
4. FFI (dart:ffi)

---

## Decision

**Usar Event Channel para streaming de resultados de detecção**, com controle via Method Channel.

---

## Rationale

### Comparação de Abordagens

| Abordagem | Latência | Complexidade | Adequação |
|-----------|----------|--------------|-----------|
| Method Channel (polling) | Alta (~100ms/call) | Baixa | ❌ Ruim |
| Event Channel (stream) | Baixa (<20ms) | Média | ✅ Ideal |
| Platform Views | Mínima | Alta | ⚠️ Overkill |
| FFI | Mínima | Muito alta | ⚠️ Overkill |

### Por que Event Channel?

1. **Streaming nativo** - ideal para fluxo contínuo de frames
2. **Backpressure automático** - Flutter gerencia buffer
3. **Baixa latência** - dados fluem sem polling
4. **API familiar** - Stream<T> no Dart

### Por que não Method Channel puro?

- **Polling é ineficiente** - chamadas repetitivas
- **Latência acumulada** - cada call tem overhead
- **Não é streaming** - não foi feito para fluxo contínuo

### Por que não Platform Views?

- **Overkill** - apenas precisamos dos dados, não embed a view
- **Complexidade** - gerenciar lifecycle da native view
- **Performance** - overhead de composição

---

## Consequences

### Positive

- ✅ **Streaming eficiente** de resultados de detecção
- ✅ **API limpa** no Dart (Stream<DetectionResult>)
- ✅ **Controle de lifecycle** via Method Channel
- ✅ **Testável** - pode mockar o stream

### Negative

- ⚠️ **Dois tipos de channel** para manter
- ⚠️ **Serialização JSON** dos resultados (overhead pequeno)
- ⚠️ **Gerenciar buffer** se UI estiver lenta

### Risks

| Risco | Mitigação |
|-------|-----------|
| Memory leak na stream | Cancelar stream no dispose |
| UI não consegue processar | Throttle no lado nativo |
| Crash no nativo | Error handling robusto |

---

## Implementation

### Arquitetura

```
┌─────────────────────────────────────────────────────────────┐
│                         FLUTTER                              │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │              DetectionController                     │    │
│  │                                                      │    │
│  │  StreamSubscription<DetectionResult> _subscription  │    │
│  │                                                      │    │
│  │  void startDetection(ColorProfile profile) {        │    │
│  │    _methodChannel.invokeMethod('start', profile);   │    │
│  │    _subscription = _eventChannel                    │    │
│  │      .receiveBroadcastStream()                      │    │
│  │      .map(DetectionResult.fromJson)                 │    │
│  │      .listen(_onDetectionResult);                   │    │
│  │  }                                                  │    │
│  └─────────────────────────────────────────────────────┘    │
│                         │                                    │
│              ┌──────────┴──────────┐                        │
│              │                     │                        │
│      MethodChannel           EventChannel                   │
│      (control)               (results)                      │
│              │                     │                        │
├──────────────┼─────────────────────┼────────────────────────┤
│              │        NATIVE       │                        │
│              ▼                     ▼                        │
│  ┌───────────────────┐  ┌───────────────────────────────┐  │
│  │  MethodHandler    │  │  EventChannel.StreamHandler   │  │
│  │                   │  │                               │  │
│  │  start(profile)   │  │  onListen() → startCamera()  │  │
│  │  stop()           │  │  onCancel() → stopCamera()   │  │
│  │  setSensitivity() │  │                               │  │
│  └───────────────────┘  │  cameraCallback(frame) {     │  │
│                         │    result = detector.process()│  │
│                         │    eventSink.success(result)  │  │
│                         │  }                            │  │
│                         └───────────────────────────────┘  │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Código Flutter

```dart
// lib/features/detection/data/native_detector_impl.dart

class NativeDetectorImpl implements NativeDetector {
  static const _methodChannel = MethodChannel('arrowfinder/detection');
  static const _eventChannel = EventChannel('arrowfinder/detection/results');

  StreamSubscription? _subscription;
  final _resultController = StreamController<DetectionResult>.broadcast();

  @override
  Stream<DetectionResult> get results => _resultController.stream;

  @override
  Future<void> startDetection(ColorProfile profile) async {
    // Enviar configuração via method channel
    await _methodChannel.invokeMethod('start', {
      'colors': profile.colors.map((c) => c.toJson()).toList(),
      'sensitivity': profile.sensitivity,
    });

    // Escutar resultados via event channel
    _subscription = _eventChannel
        .receiveBroadcastStream()
        .map((data) => DetectionResult.fromJson(data as Map<String, dynamic>))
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

  void dispose() {
    stopDetection();
    _resultController.close();
  }
}
```

### Código Android (Kotlin)

```kotlin
// android/.../DetectionPlugin.kt

class DetectionPlugin : FlutterPlugin, MethodChannel.MethodCallHandler,
    EventChannel.StreamHandler {

    private lateinit var methodChannel: MethodChannel
    private lateinit var eventChannel: EventChannel
    private var eventSink: EventChannel.EventSink? = null

    private val detector = ColorDetector()
    private var cameraManager: CameraManager? = null

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        methodChannel = MethodChannel(binding.binaryMessenger, "arrowfinder/detection")
        methodChannel.setMethodCallHandler(this)

        eventChannel = EventChannel(binding.binaryMessenger, "arrowfinder/detection/results")
        eventChannel.setStreamHandler(this)
    }

    // Method Channel Handler
    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "start" -> {
                val colors = parseColors(call.argument("colors"))
                val sensitivity = call.argument<Double>("sensitivity") ?: 0.5
                detector.configure(colors, sensitivity)
                result.success(null)
            }
            "stop" -> {
                cameraManager?.stop()
                result.success(null)
            }
            "setSensitivity" -> {
                val value = call.argument<Double>("value") ?: 0.5
                detector.setSensitivity(value)
                result.success(null)
            }
            else -> result.notImplemented()
        }
    }

    // Event Channel Handler
    override fun onListen(arguments: Any?, events: EventChannel.EventSink?) {
        eventSink = events
        startCamera()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        cameraManager?.stop()
    }

    private fun startCamera() {
        cameraManager = CameraManager(context) { frame ->
            // Processar frame em background thread
            CoroutineScope(Dispatchers.Default).launch {
                val startTime = System.currentTimeMillis()
                val regions = detector.processFrame(frame)
                val processingTime = System.currentTimeMillis() - startTime

                val result = mapOf(
                    "regions" to regions.map { it.toMap() },
                    "processingTimeMs" to processingTime,
                    "timestamp" to System.currentTimeMillis()
                )

                withContext(Dispatchers.Main) {
                    eventSink?.success(result)
                }
            }
        }
        cameraManager?.start()
    }
}
```

### Código iOS (Swift)

```swift
// ios/Runner/Detection/DetectionPlugin.swift

class DetectionPlugin: NSObject, FlutterPlugin, FlutterStreamHandler {

    private var methodChannel: FlutterMethodChannel?
    private var eventChannel: FlutterEventChannel?
    private var eventSink: FlutterEventSink?

    private let detector = ColorDetector()
    private var cameraManager: CameraManager?

    static func register(with registrar: FlutterPluginRegistrar) {
        let instance = DetectionPlugin()

        instance.methodChannel = FlutterMethodChannel(
            name: "arrowfinder/detection",
            binaryMessenger: registrar.messenger()
        )
        registrar.addMethodCallDelegate(instance, channel: instance.methodChannel!)

        instance.eventChannel = FlutterEventChannel(
            name: "arrowfinder/detection/results",
            binaryMessenger: registrar.messenger()
        )
        instance.eventChannel?.setStreamHandler(instance)
    }

    // Method Channel Handler
    func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "start":
            guard let args = call.arguments as? [String: Any],
                  let colors = args["colors"] as? [[String: Any]],
                  let sensitivity = args["sensitivity"] as? Double else {
                result(FlutterError(code: "INVALID_ARGS", message: nil, details: nil))
                return
            }
            detector.configure(colors: parseColors(colors), sensitivity: sensitivity)
            result(nil)

        case "stop":
            cameraManager?.stop()
            result(nil)

        case "setSensitivity":
            guard let args = call.arguments as? [String: Any],
                  let value = args["value"] as? Double else {
                result(FlutterError(code: "INVALID_ARGS", message: nil, details: nil))
                return
            }
            detector.setSensitivity(value)
            result(nil)

        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // Event Channel Handler
    func onListen(withArguments arguments: Any?,
                  eventSink events: @escaping FlutterEventSink) -> FlutterError? {
        self.eventSink = events
        startCamera()
        return nil
    }

    func onCancel(withArguments arguments: Any?) -> FlutterError? {
        self.eventSink = nil
        cameraManager?.stop()
        return nil
    }

    private func startCamera() {
        cameraManager = CameraManager { [weak self] frame in
            guard let self = self else { return }

            DispatchQueue.global(qos: .userInteractive).async {
                let startTime = Date()
                let regions = self.detector.processFrame(frame)
                let processingTime = Date().timeIntervalSince(startTime) * 1000

                let result: [String: Any] = [
                    "regions": regions.map { $0.toDictionary() },
                    "processingTimeMs": Int(processingTime),
                    "timestamp": Int(Date().timeIntervalSince1970 * 1000)
                ]

                DispatchQueue.main.async {
                    self.eventSink?(result)
                }
            }
        }
        cameraManager?.start()
    }
}
```

### Formato do DetectionResult

```json
{
  "regions": [
    {
      "x": 120,
      "y": 340,
      "width": 45,
      "height": 30,
      "confidence": 0.87,
      "matchedColorIndex": 0
    },
    {
      "x": 450,
      "y": 210,
      "width": 38,
      "height": 25,
      "confidence": 0.72,
      "matchedColorIndex": 1
    }
  ],
  "processingTimeMs": 42,
  "timestamp": 1705334400000
}
```

---

## Performance Considerations

### Throttling

Se a UI não conseguir processar a tempo, implementar throttle no lado nativo:

```kotlin
private var lastEmitTime = 0L
private val minInterval = 66L // ~15 FPS max

private fun emitResult(result: Map<String, Any>) {
    val now = System.currentTimeMillis()
    if (now - lastEmitTime >= minInterval) {
        eventSink?.success(result)
        lastEmitTime = now
    }
}
```

### Memory Management

```dart
// Garantir cleanup no dispose
class DetectionScreen extends ConsumerStatefulWidget {
  @override
  void dispose() {
    ref.read(detectionControllerProvider).stopDetection();
    super.dispose();
  }
}
```

---

## Follow-up Actions

- [x] Documentar decisão (este ADR)
- [ ] Implementar DetectionPlugin (Android)
- [ ] Implementar DetectionPlugin (iOS)
- [ ] Implementar NativeDetectorImpl (Flutter)
- [ ] Adicionar testes de integração
- [ ] Profiling de memória

---

## Related ADRs

- ADR-001: Abordagem de Processamento de Imagem

## Related Stories

- US-003: Detecção em Tempo Real

---

## References

- [Flutter Platform Channels](https://docs.flutter.dev/platform-integration/platform-channels)
- [EventChannel Documentation](https://api.flutter.dev/flutter/services/EventChannel-class.html)
- [CameraX Android](https://developer.android.com/training/camerax)
- [AVFoundation iOS](https://developer.apple.com/av-foundation/)

---

*ADR criado pelo Architect Agent*
