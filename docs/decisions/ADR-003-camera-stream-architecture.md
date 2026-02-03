# ADR-003: Camera Stream Architecture - Flutter-Controlled vs Native-Controlled

**Status:** Accepted ✅
**Decision Date:** 2026-02-02
**Decided by:** Architect Agent
**Technical Story:** US-003 Detecção em Tempo Real

---

## Context

O ADR-002 propôs usar **EventChannel** com câmera controlada pelo código nativo para streaming de resultados de detecção. Durante o desenvolvimento do spike, uma abordagem alternativa foi implementada e validada:

- **Flutter controla a câmera** via package `camera` com `startImageStream`
- **Frames são enviados para nativo** via MethodChannel
- **Resultados retornam sincronamente** por frame

Precisamos formalizar qual abordagem adotar para produção.

### Requisitos (US-003)
- FPS de processamento >= 15 (target: 20)
- Tempo de processamento por frame <= 66ms (target: 50ms)
- Latência captura→overlay <= 200ms
- Consumo de RAM <= 500MB
- Suporte a Android e iOS

---

## Decision

**Adotar a abordagem Flutter-Controlled (spike atual)** em vez da Native-Controlled (ADR-002).

Usar **`camera.startImageStream` + MethodChannel síncrono** para processamento de frames.

---

## Rationale

### Benchmarks do Spike (Device: Xiaomi Redmi Note 8)

| Métrica | Resultado | Target | Status |
|---------|-----------|--------|--------|
| FPS médio | 18-22 | >= 15 | ✅ |
| Tempo/frame | 40-55ms | <= 66ms | ✅ |
| Latência total | ~80-120ms | <= 200ms | ✅ |
| RAM | ~250MB | <= 500MB | ✅ |

### Comparação de Abordagens

| Aspecto | Flutter-Controlled (Spike) | Native-Controlled (ADR-002) |
|---------|---------------------------|----------------------------|
| Controle da câmera | Flutter (`camera` pkg) | Nativo (Camera2/AVFoundation) |
| Comunicação | MethodChannel síncrono | EventChannel stream |
| Código Flutter | Usa package maduro | Apenas recebe eventos |
| Código nativo | Apenas processamento | Camera + processamento |
| Portabilidade | Alta (camera pkg abstrai) | Baixa (código duplicado) |
| Complexidade | Média | Alta |
| Validado | ✅ Spike funciona | ❌ Não implementado |

### Por que Flutter-Controlled?

1. **Já validado em spike** - 20+ FPS em device de referência
2. **Menos código nativo** - Nativo só faz processamento de imagem
3. **Package `camera` maduro** - Abstrai diferenças Android/iOS
4. **Simplicidade** - Uma implementação Flutter, não duas nativas
5. **Manutenibilidade** - Mais fácil de debugar e evoluir

### Por que não Native-Controlled (ADR-002)?

1. **Complexidade** - Gerenciar Camera2 (Android) + AVFoundation (iOS)
2. **Duplicação** - Lógica de câmera em Kotlin E Swift
3. **Overhead desnecessário** - EventChannel adiciona latência
4. **Não validado** - Seria implementar do zero

### Trade-offs Aceitos

| Trade-off | Mitigação |
|-----------|-----------|
| Overhead de serialização YUV | ByteArray direto, sem encoding JSON |
| MethodChannel por frame | Processamento síncrono minimiza overhead |
| Flutter controla frame rate | `minProcessInterval` no lado Flutter |

---

## Consequences

### Positive

- ✅ **Código validado** - Spike já atinge targets de performance
- ✅ **Menor complexidade** - Menos código nativo para manter
- ✅ **Portabilidade** - iOS usa mesma interface Flutter
- ✅ **Debugging facilitado** - Pode inspecionar frames no Flutter
- ✅ **Package maduro** - `camera` tem comunidade ativa

### Negative

- ⚠️ **Serialização de frames** - YUV420 enviado via platform channel
  - Mitigação: ByteArray direto, sem encoding, ~1-2ms overhead
- ⚠️ **Throttling no Flutter** - Controle de FPS no Dart
  - Mitigação: `minFrameInterval` + `isProcessingFrame` flag
- ⚠️ **Dependência de package** - `camera` pode ter bugs
  - Mitigação: Versão pinada, fallback documentado

### Risks

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| Package `camera` depreca | Baixa | Alto | Alternativa: camera_android/camera_avfoundation |
| Performance insuficiente iOS | Média | Alto | Spike iOS para validar antes de produção |
| Memory leak em streams | Média | Médio | Dispose patterns + profiling |

---

## Implementation

### Arquitetura Final

```
┌─────────────────────────────────────────────────────────────────┐
│                          FLUTTER                                 │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│   ┌──────────────────┐         ┌───────────────────────────┐   │
│   │   camera pkg     │         │   SearchModeController     │   │
│   │                  │         │                            │   │
│   │ startImageStream │─────────│ _processFrame(CameraImage) │   │
│   │                  │  frames │                            │   │
│   └──────────────────┘         │   - Throttle (50ms min)   │   │
│                                │   - Skip if processing    │   │
│                                │   - Track FPS metrics     │   │
│                                └─────────────┬──────────────┘   │
│                                              │                   │
│                                              │ YUV420 + metadata │
│                                              ▼                   │
│                                    ┌────────────────────┐       │
│                                    │   MethodChannel    │       │
│                                    │ "arrowfinder/      │       │
│                                    │  detection"        │       │
│                                    └────────┬───────────┘       │
│                                              │                   │
├──────────────────────────────────────────────┼───────────────────┤
│                                    NATIVE    │                   │
│                                              ▼                   │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │                    DetectionPlugin                         │ │
│   │                                                            │ │
│   │  configure(colors, sensitivity)                           │ │
│   │  processFrame(yPlane, uPlane, vPlane, metadata)          │ │
│   │  setSensitivity(value)                                    │ │
│   │                                                            │ │
│   │  ┌─────────────────────┐    ┌────────────────────────┐   │ │
│   │  │   YUV → Bitmap      │───▶│    ColorDetector       │   │ │
│   │  │   (2x downsampling) │    │                        │   │ │
│   │  └─────────────────────┘    │  - HSV color matching  │   │ │
│   │                             │  - Region detection    │   │ │
│   │                             │  - Confidence scoring  │   │ │
│   │                             └────────────────────────┘   │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                              │                   │
│                                              │ DetectionResult   │
│                                              ▼                   │
│   ┌───────────────────────────────────────────────────────────┐ │
│   │  { regions: [...], processingTimeMs, frameWidth/Height }  │ │
│   └───────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### API Contracts

#### MethodChannel: `arrowfinder/detection`

**configure**
```dart
// Request
{
  'colors': [
    {'h': 30.0, 's': 0.9, 'v': 0.9},  // Laranja
    {'h': 0.0, 's': 0.9, 'v': 0.9},   // Vermelho
  ],
  'sensitivity': 0.7  // 0.0-1.0
}

// Response
{'status': 'configured'}
```

**processFrame**
```dart
// Request
{
  'width': 720,
  'height': 480,
  'yPlane': Uint8List,        // Y channel bytes
  'yRowStride': 720,
  'uPlane': Uint8List,        // U channel bytes
  'vPlane': Uint8List,        // V channel bytes
  'uvRowStride': 360,
  'uvPixelStride': 1,
  'sensorOrientation': 90,    // Rotação do sensor
}

// Response
{
  'regions': [
    {
      'x': 120,
      'y': 340,
      'width': 45,
      'height': 30,
      'confidence': 0.87,
      'matchedColorIndex': 0
    }
  ],
  'processingTimeMs': 42,
  'timestamp': 1707091200000,
  'frameWidth': 360,          // Após downsampling
  'frameHeight': 240
}
```

**setSensitivity**
```dart
// Request
{'value': 0.8}

// Response
{'status': 'updated'}
```

### SearchModeController Interface

```dart
/// Controller para gerenciar o estado do modo busca
abstract class SearchModeController {
  /// Estado atual da busca
  SearchState get state;

  /// Stream de resultados de detecção
  Stream<DetectionResult> get detectionResults;

  /// Stream de métricas de performance
  Stream<PerformanceMetrics> get performanceMetrics;

  /// Inicia a busca com um perfil
  Future<void> startSearch(ColorProfile profile);

  /// Pausa a busca (mantém câmera ativa, para processamento)
  Future<void> pauseSearch();

  /// Retoma a busca após pausa
  Future<void> resumeSearch();

  /// Encerra a busca completamente
  Future<void> stopSearch({bool found = false});

  /// Atualiza sensibilidade em tempo real
  Future<void> updateSensitivity(double value);

  /// Libera recursos
  void dispose();
}

/// Estados possíveis do modo busca
enum SearchState {
  idle,       // Não iniciado
  starting,   // Inicializando câmera
  active,     // Buscando ativamente
  paused,     // Pausado pelo usuário
  resuming,   // Retomando após pausa/background
  stopping,   // Encerrando
}

/// Métricas de performance para monitoramento
class PerformanceMetrics {
  final double averageFps;
  final int lastProcessingTimeMs;
  final int frameCount;
  final double? averageLuminance;  // Para indicador de luz

  bool get isSlowProcessing => averageFps < 10;
  bool get isLowLight => (averageLuminance ?? 128) < 50;
  bool get isOverexposed => (averageLuminance ?? 128) > 220;
}
```

### iOS Implementation Notes

**Documento de Design Detalhado:** [design-ios-detection-plugin.md](../architecture/design-ios-detection-plugin.md)

#### Diferenças Críticas Android vs iOS

| Aspecto | Android | iOS | Impacto |
|---------|---------|-----|---------|
| **Formato YUV** | YUV_420_888 (3 planes) | NV12 (Y + UV interleaved) | Conversão diferente |
| **API de imagem** | Bitmap | vImage/CGImage | APIs diferentes |
| **Otimização** | Manual loops | Accelerate framework | iOS pode ser mais rápido |

#### Estrutura de Arquivos iOS

```
ios/Runner/Detection/
├── Models.swift            ← HSVColor, DetectedRegion
├── ColorDetector.swift     ← Algoritmo HSV (port do Kotlin)
└── DetectionPlugin.swift   ← Bridge Flutter (FlutterPlugin)
```

#### Ajuste Flutter para iOS

O `NativeDetectorImpl.dart` deve enviar formato diferente para iOS:

```dart
if (Platform.isAndroid) {
  // 3 planes: Y, U, V
  args = {'yPlane': ..., 'uPlane': ..., 'vPlane': ...};
} else {
  // 2 planes: Y + UV interleaved (NV12)
  args = {'yPlane': ..., 'uvPlane': ...};
}
```

#### Estimativa iOS

| Componente | Pontos | Status |
|------------|--------|--------|
| ColorDetector.swift | 1.5 | Pendente |
| DetectionPlugin.swift | 1 | Pendente |
| Conversão NV12 | 0.5 | Pendente |
| **Total** | **3** | Pendente |

---

## Supersedes

Este ADR atualiza a decisão do **ADR-002** sobre comunicação Flutter↔Native:

- **ADR-002** propôs: EventChannel com câmera nativa
- **ADR-003** decide: MethodChannel com câmera Flutter

O ADR-002 permanece válido para a arquitetura geral, mas a implementação específica segue este ADR.

---

## Follow-up Actions

### Android (v1.0) - Concluído
- [x] Documentar decisão (este ADR)
- [x] Implementar SearchModeController (Flutter)
- [x] Extrair DetectionTestScreen → SearchScreen
- [x] Adicionar handling de background (WidgetsBindingObserver)
- [x] Adicionar feedback tátil (vibration package)
- [ ] Testes de performance em dispositivos de referência

### iOS (v1.0.1) - Pendente
- [x] Design técnico documentado ([design-ios-detection-plugin.md](../architecture/design-ios-detection-plugin.md))
- [ ] Implementar iOS ColorDetector.swift
- [ ] Implementar iOS DetectionPlugin.swift
- [ ] Registrar plugin no AppDelegate.swift
- [ ] Ajustar NativeDetectorImpl.dart (formato NV12)
- [ ] Testes de performance no iPhone XR

---

## Related ADRs

- ADR-001: Abordagem de Processamento de Imagem
- ADR-002: Arquitetura de Detecção em Tempo Real (parcialmente superseded)

## Related Stories

- US-003: Detecção em Tempo Real

---

## References

- [Flutter Camera Package](https://pub.dev/packages/camera)
- [Platform Channels Performance](https://medium.com/flutter/platform-channels-in-flutter-52ee928d5b2)
- [YUV420 to RGB Conversion](https://en.wikipedia.org/wiki/YUV)
- [Spike Implementation](../arrow_finder_spike/lib/main.dart)

---

*ADR criado pelo Architect Agent*
