# ADR-001: Abordagem de Processamento de Imagem

**Status:** Accepted ✅
**Decision Date:** 2026-01-15
**Decided by:** Architect Agent
**Technical Story:** US-003 Detecção em Tempo Real

---

## Context

O Arrow Finder precisa processar frames de vídeo em tempo real para detectar cores específicas (penas/nocks das flechas). O requisito é manter **>15 FPS** em dispositivos de médio porte (ex: Samsung Galaxy A30, iPhone 8).

O processamento envolve:
1. Capturar frame da câmera
2. Redimensionar para resolução de processamento
3. Converter RGB para HSV
4. Comparar cada pixel com cores do perfil
5. Criar máscara binária
6. Detectar contornos/regiões
7. Retornar bounding boxes

A conversão RGB→HSV e a detecção de contornos são operações computacionalmente intensivas.

---

## Decision

**Usar processamento nativo (Kotlin/Swift) com OpenCV** em vez de processamento em Dart puro.

---

## Rationale

### Benchmarks Estimados

| Abordagem | Frame 640x480 | FPS Estimado | Viável? |
|-----------|---------------|--------------|---------|
| Dart puro (`image` package) | ~150-200ms | 5-6 FPS | ❌ |
| Dart + Isolate | ~100-150ms | 7-10 FPS | ❌ |
| Kotlin/Swift nativo | ~30-50ms | 20-30 FPS | ✅ |
| OpenCV nativo otimizado | ~20-40ms | 25-40 FPS | ✅ |

### Por que Dart puro não funciona?

1. **Dart é single-threaded por natureza** - mesmo com isolates, há overhead de comunicação
2. **Package `image` não é otimizado** para tempo real
3. **Operações pixel-a-pixel** são lentas em linguagens interpretadas
4. **Garbage collection** pode causar stuttering

### Por que OpenCV?

1. **Altamente otimizado** - usa SIMD, NEON (ARM), SSE (x86)
2. **Funções prontas** - cvtColor, inRange, findContours
3. **Testado em produção** - milhões de apps usam
4. **Disponível para ambas plataformas** - Android e iOS

### Alternativas Consideradas

#### A1: Dart puro com package `image`
- ❌ **Rejeitado** - muito lento para tempo real
- Benchmark: ~5 FPS em device médio

#### A2: Dart com FFI para C
- ⚠️ **Considerado** - performance boa, mas complexidade alta
- Requer manter código C separado
- Debugging difícil

#### A3: RenderScript (Android) / Metal (iOS)
- ⚠️ **Considerado** - máxima performance (GPU)
- Complexidade muito alta
- Código completamente diferente por plataforma
- Overkill para o caso de uso

#### A4: Processamento nativo sem OpenCV
- ⚠️ **Backup** - se OpenCV der problemas
- Implementar conversão HSV e contornos manualmente
- Menos otimizado, mas viável

---

## Consequences

### Positive

- ✅ Performance suficiente para >15 FPS
- ✅ OpenCV já tem funções otimizadas
- ✅ Código nativo tem acesso direto à câmera
- ✅ Menor latência (sem serialização de frames)

### Negative

- ⚠️ **Código em 3 linguagens** (Dart + Kotlin + Swift)
- ⚠️ **Setup de OpenCV** pode ser trabalhoso
- ⚠️ **Duplicação de lógica** entre Android e iOS
- ⚠️ **Debugging mais complexo**

### Risks

| Risco | Mitigação |
|-------|-----------|
| Setup complexo de OpenCV | Documentar processo detalhadamente |
| Diferenças Android/iOS | Definir interface comum clara |
| Manutenção de código nativo | Manter lógica nativa mínima |

---

## Implementation

### Setup OpenCV Android

```kotlin
// build.gradle (app)
dependencies {
    implementation 'org.opencv:opencv:4.8.0'
}
```

### Setup OpenCV iOS

```ruby
# Podfile
pod 'OpenCV', '~> 4.8.0'
```

### Interface Comum

```dart
// lib/features/detection/data/native_detector.dart
abstract class NativeDetector {
  Stream<DetectionResult> startDetection(ColorProfile profile);
  void stopDetection();
  void updateSensitivity(double value);
}

class DetectionResult {
  final List<DetectedRegion> regions;
  final int processingTimeMs;
  final int frameNumber;
}

class DetectedRegion {
  final Rect boundingBox;
  final double confidence;
  final Color matchedColor;
}
```

### Código Nativo (Exemplo Kotlin)

```kotlin
// android/.../ColorDetector.kt
class ColorDetector {
    private var isRunning = false

    fun processFrame(
        frame: Mat,
        targetColors: List<HSVColor>,
        sensitivity: Float
    ): List<DetectedRegion> {
        // 1. Resize
        val resized = Mat()
        Imgproc.resize(frame, resized, Size(640.0, 480.0))

        // 2. Convert to HSV
        val hsv = Mat()
        Imgproc.cvtColor(resized, hsv, Imgproc.COLOR_BGR2HSV)

        // 3. Create mask for each color
        val combinedMask = Mat.zeros(hsv.size(), CvType.CV_8UC1)
        for (color in targetColors) {
            val mask = Mat()
            val tolerance = sensitivity * 30 // 0-30 degrees
            Core.inRange(
                hsv,
                Scalar(color.h - tolerance, color.s - 50, color.v - 50),
                Scalar(color.h + tolerance, color.s + 50, color.v + 50),
                mask
            )
            Core.bitwise_or(combinedMask, mask, combinedMask)
        }

        // 4. Morphological operations
        val kernel = Imgproc.getStructuringElement(Imgproc.MORPH_RECT, Size(5.0, 5.0))
        Imgproc.morphologyEx(combinedMask, combinedMask, Imgproc.MORPH_CLOSE, kernel)
        Imgproc.morphologyEx(combinedMask, combinedMask, Imgproc.MORPH_OPEN, kernel)

        // 5. Find contours
        val contours = mutableListOf<MatOfPoint>()
        Imgproc.findContours(
            combinedMask,
            contours,
            Mat(),
            Imgproc.RETR_EXTERNAL,
            Imgproc.CHAIN_APPROX_SIMPLE
        )

        // 6. Filter and create results
        return contours
            .filter { Imgproc.contourArea(it) > 100 }
            .map { contour ->
                val rect = Imgproc.boundingRect(contour)
                DetectedRegion(
                    boundingBox = rect,
                    confidence = calculateConfidence(contour, combinedMask)
                )
            }
    }
}
```

---

## Follow-up Actions

- [x] Documentar decisão (este ADR)
- [ ] Configurar OpenCV no projeto Android
- [ ] Configurar OpenCV no projeto iOS
- [ ] Implementar ColorDetector (Kotlin)
- [ ] Implementar ColorDetector (Swift)
- [ ] Criar Platform Channel
- [ ] Testar performance em devices de referência

---

## Related ADRs

- ADR-002: Arquitetura de Detecção em Tempo Real

## Related Stories

- US-003: Detecção em Tempo Real

---

## References

- [OpenCV Android Tutorial](https://docs.opencv.org/4.x/d5/df8/tutorial_dev_with_OCV_on_Android.html)
- [OpenCV iOS Tutorial](https://docs.opencv.org/4.x/d5/da3/tutorial_ios_install.html)
- [Flutter Platform Channels](https://docs.flutter.dev/platform-integration/platform-channels)
- [Image Processing Performance Comparison](https://blog.mindorks.com/android-camera2-api-with-opencv/)

---

*ADR criado pelo Architect Agent*
