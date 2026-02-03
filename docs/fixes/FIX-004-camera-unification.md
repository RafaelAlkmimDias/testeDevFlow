# FIX-004: Unificação da Câmera (Preview + Detecção)

**Data:** 2026-01-28
**Arquivos:**
- `arrow_finder_spike/lib/main.dart`
- `arrow_finder_spike/android/.../DetectionPlugin.kt`
**Tipo:** Refatoração / Bug Fix
**Severidade:** Crítico

## Problema

O preview da câmera congelava após ~2 segundos de iniciar a detecção. Os quadrados de detecção apareciam apenas no momento inicial.

## Causa Raiz

**Conflito de recursos de câmera.** Duas instâncias tentavam acessar a mesma câmera física:

1. **Flutter `camera` package** - Abria câmera para preview
2. **DetectionPlugin nativo** - Abria câmera via Camera2 API para detecção

Quando o plugin nativo iniciava sua câmera, "roubava" o acesso do Flutter, causando o congelamento do preview.

## Arquitetura Anterior (Problemática)

```
┌─────────────────────┐     ┌─────────────────────┐
│  Flutter Camera     │     │  Native Camera2     │
│  (preview)          │     │  (detecção)         │
└─────────┬───────────┘     └─────────┬───────────┘
          │                           │
          ▼                           ▼
    ┌───────────┐               ┌───────────┐
    │  Câmera   │◄── CONFLITO ──►│  Câmera   │
    │  Física   │               │  Física   │
    └───────────┘               └───────────┘
```

## Arquitetura Nova (Unificada)

```
┌─────────────────────────────────────────┐
│           Flutter Camera                 │
│   (preview + startImageStream)          │
└─────────────────┬───────────────────────┘
                  │
                  │ CameraImage frames
                  ▼
┌─────────────────────────────────────────┐
│     MethodChannel.processFrame          │
│     (envia YUV planes para nativo)      │
└─────────────────┬───────────────────────┘
                  │
                  ▼
┌─────────────────────────────────────────┐
│        DetectionPlugin (Kotlin)         │
│   - Recebe frames via MethodChannel     │
│   - Converte YUV → RGB                  │
│   - Processa detecção                   │
│   - Retorna regiões detectadas          │
└─────────────────────────────────────────┘
```

## Mudanças Implementadas

### Flutter (`main.dart`)

**Removido:**
- Import do `NativeDetectorImpl`
- EventChannel subscription

**Adicionado:**
- `startImageStream(_processFrame)` para capturar frames
- Envio de frames via MethodChannel com dados YUV:
  ```dart
  await _methodChannel.invokeMethod('processFrame', {
    'width': image.width,
    'height': image.height,
    'yPlane': image.planes[0].bytes,
    'yRowStride': image.planes[0].bytesPerRow,
    'uPlane': image.planes[1].bytes,
    'vPlane': image.planes[2].bytes,
    'uvRowStride': image.planes[1].bytesPerRow,
    'uvPixelStride': image.planes[1].bytesPerPixel ?? 1,
  });
  ```

### Kotlin (`DetectionPlugin.kt`)

**Removido:**
- Camera2 API (CameraDevice, CameraCaptureSession, ImageReader)
- EventChannel e StreamHandler
- ActivityAware interface
- Background thread management
- Método `startCamera()`, `stopCamera()`, etc.

**Adicionado:**
- Método `processFrame` no MethodChannel handler
- Função `yuvToBitmap` que recebe ByteArrays diretamente
- Processamento síncrono (sem coroutines para câmera)

**Código simplificado de ~340 linhas para ~180 linhas.**

## Fluxo de Dados

1. Flutter inicia `startImageStream`
2. Cada frame (CameraImage) é recebido no callback
3. Rate limiting: processa 1 frame a cada 50ms (~20 FPS)
4. Frame YUV enviado via MethodChannel para Kotlin
5. Kotlin converte YUV→RGB (com downsampling 2x)
6. ColorDetector processa bitmap
7. Resultado retornado sincronamente
8. Flutter atualiza overlay com regiões detectadas

## Benefícios

1. **Sem conflito de câmera** - Uma única instância de câmera
2. **Preview fluido** - Nunca congela
3. **Código mais simples** - Menos gerenciamento de estado
4. **Melhor controle de taxa** - Rate limiting no lado Flutter
5. **Menor uso de memória** - Sem buffers duplicados

## Validação

```bash
flutter analyze  # No issues found!
flutter build apk --debug  # Build successful
```

## Observações

- O `NativeDetectorImpl` e `native_detector.dart` não são mais usados pelo main.dart
- Podem ser removidos em cleanup futuro ou mantidos para referência
- A comunicação agora é puramente via MethodChannel (sem EventChannel)
