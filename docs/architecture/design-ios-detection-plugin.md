# Design: iOS Detection Plugin (v1.0.1)

**Status:** Approved
**Date:** 2026-02-02
**Author:** Architect Agent
**Related Story:** US-003 Detecção em Tempo Real
**Related ADR:** ADR-003 Camera Stream Architecture

---

## 1. Objetivo

Implementar o iOS Detection Plugin para paridade funcional com Android, permitindo detecção de cores em tempo real no iOS com performance >= 15 FPS no iPhone XR.

---

## 2. Escopo

### Incluído
- `ColorDetector.swift` - Algoritmo de detecção HSV (port do Kotlin)
- `DetectionPlugin.swift` - Bridge Flutter ↔ iOS via MethodChannel
- Registro no AppDelegate
- Ajuste na interface Flutter para formato YUV iOS

### Excluído
- Mudanças no algoritmo de detecção
- Novas features (apenas paridade)
- Otimizações de performance além do necessário

---

## 3. Arquitetura

### 3.1 Estrutura de Arquivos

```
arrow_finder_spike/
└── ios/
    └── Runner/
        ├── AppDelegate.swift           ← Atualizar: registrar plugin
        └── Detection/                   ← NOVO diretório
            ├── ColorDetector.swift     ← NOVO: Algoritmo HSV
            ├── DetectionPlugin.swift   ← NOVO: Bridge Flutter
            └── Models.swift            ← NOVO: HSVColor, DetectedRegion
```

### 3.2 Diagrama de Componentes

```
┌─────────────────────────────────────────────────────────────────┐
│                           FLUTTER                                │
│                                                                  │
│   SearchModeController                                           │
│        │                                                         │
│        │ CameraImage (YUV)                                       │
│        ▼                                                         │
│   NativeDetectorImpl                                             │
│        │                                                         │
│        │ Platform.isIOS?                                         │
│        │   yPlane + uvPlane (NV12)                              │
│        │ Platform.isAndroid?                                     │
│        │   yPlane + uPlane + vPlane (YUV420)                    │
│        ▼                                                         │
│   MethodChannel('arrowfinder/detection')                        │
│                                                                  │
├──────────────────────────────────────────────────────────────────┤
│                              iOS                                 │
│                                                                  │
│   DetectionPlugin (FlutterPlugin)                               │
│        │                                                         │
│        ├─── configure(colors, sensitivity)                       │
│        ├─── setSensitivity(value)                               │
│        └─── processFrame(yPlane, uvPlane, width, height)        │
│                  │                                               │
│                  ▼                                               │
│        ┌─────────────────┐                                       │
│        │ YUV NV12 → RGB  │  (Accelerate vImage)                 │
│        │ 2x downsampling │                                       │
│        └────────┬────────┘                                       │
│                 │                                                │
│                 ▼                                                │
│        ┌─────────────────┐                                       │
│        │  ColorDetector  │                                       │
│        │                 │                                       │
│        │  - RGB → HSV    │                                       │
│        │  - Color match  │                                       │
│        │  - Find regions │                                       │
│        └────────┬────────┘                                       │
│                 │                                                │
│                 ▼                                                │
│        [DetectedRegion] → FlutterResult                         │
│                                                                  │
└──────────────────────────────────────────────────────────────────┘
```

---

## 4. Especificação Técnica

### 4.1 Models.swift

```swift
import Foundation

/// Cor no espaço HSV
struct HSVColor {
    let h: Float  // Hue: 0-360 graus
    let s: Float  // Saturation: 0-1
    let v: Float  // Value/Brightness: 0-1

    init(h: Float, s: Float, v: Float) {
        self.h = h
        self.s = s
        self.v = v
    }

    init?(from dictionary: [String: Any]) {
        guard let h = dictionary["h"] as? NSNumber,
              let s = dictionary["s"] as? NSNumber,
              let v = dictionary["v"] as? NSNumber else {
            return nil
        }
        self.h = h.floatValue
        self.s = s.floatValue
        self.v = v.floatValue
    }
}

/// Região detectada com cor compatível
struct DetectedRegion {
    let x: Int
    let y: Int
    let width: Int
    let height: Int
    let confidence: Double
    let matchedColorIndex: Int

    func toDictionary() -> [String: Any] {
        return [
            "x": x,
            "y": y,
            "width": width,
            "height": height,
            "confidence": confidence,
            "matchedColorIndex": matchedColorIndex
        ]
    }
}
```

### 4.2 ColorDetector.swift

```swift
import Foundation
import Accelerate

class ColorDetector {
    // MARK: - Properties

    private var targetColors: [HSVColor] = []
    private var sensitivity: Float = 0.5

    /// Resolução de processamento (igual ao Android)
    private let processWidth = 160
    private let processHeight = 120

    // MARK: - Configuration

    func configure(colors: [HSVColor], sensitivity: Float) {
        self.targetColors = colors
        self.sensitivity = min(max(sensitivity, 0), 1)
    }

    func setSensitivity(_ value: Float) {
        self.sensitivity = min(max(value, 0), 1)
    }

    // MARK: - Processing

    /// Processa frame RGB e retorna regiões detectadas
    func processFrame(rgbData: Data, width: Int, height: Int) -> [DetectedRegion] {
        guard !targetColors.isEmpty else { return [] }

        // Tolerâncias baseadas em sensibilidade (igual ao Android)
        let hueTolerance = 15.0 + (Double(sensitivity) * 30.0)   // 15-45 graus
        let satTolerance = 0.2 + (Double(sensitivity) * 0.3)     // 0.2-0.5
        let valTolerance = 0.2 + (Double(sensitivity) * 0.3)     // 0.2-0.5

        // Criar máscara de pixels que correspondem às cores alvo
        var mask = [Bool](repeating: false, count: width * height)

        rgbData.withUnsafeBytes { (bytes: UnsafeRawBufferPointer) in
            guard let baseAddress = bytes.baseAddress else { return }
            let pixels = baseAddress.assumingMemoryBound(to: UInt8.self)

            for i in 0..<(width * height) {
                let offset = i * 3
                let r = pixels[offset]
                let g = pixels[offset + 1]
                let b = pixels[offset + 2]

                let hsv = rgbToHsv(r: r, g: g, b: b)

                // Verificar contra cada cor alvo
                for target in targetColors {
                    if isColorMatch(hsv, target,
                                   hueTol: hueTolerance,
                                   satTol: satTolerance,
                                   valTol: valTolerance) {
                        mask[i] = true
                        break
                    }
                }
            }
        }

        // Encontrar regiões conectadas
        let regions = findRegions(mask: mask, width: width, height: height)

        // Filtrar regiões muito pequenas
        return regions.filter { $0.width > 5 && $0.height > 5 }
    }

    // MARK: - Color Conversion

    private func rgbToHsv(r: UInt8, g: UInt8, b: UInt8) -> HSVColor {
        let rf = Float(r) / 255.0
        let gf = Float(g) / 255.0
        let bf = Float(b) / 255.0

        let maxVal = max(rf, max(gf, bf))
        let minVal = min(rf, min(gf, bf))
        let delta = maxVal - minVal

        var h: Float = 0
        if delta != 0 {
            if maxVal == rf {
                h = 60.0 * fmod((gf - bf) / delta, 6.0)
            } else if maxVal == gf {
                h = 60.0 * (((bf - rf) / delta) + 2.0)
            } else {
                h = 60.0 * (((rf - gf) / delta) + 4.0)
            }
        }
        if h < 0 { h += 360.0 }

        let s = maxVal == 0 ? 0 : delta / maxVal
        let v = maxVal

        return HSVColor(h: h, s: s, v: v)
    }

    private func isColorMatch(_ hsv: HSVColor, _ target: HSVColor,
                              hueTol: Double, satTol: Double, valTol: Double) -> Bool {
        // Hue é circular (0-360)
        let hueDiff = min(
            abs(Double(hsv.h) - Double(target.h)),
            360.0 - abs(Double(hsv.h) - Double(target.h))
        )

        return hueDiff <= hueTol &&
               abs(Double(hsv.s) - Double(target.s)) <= satTol &&
               abs(Double(hsv.v) - Double(target.v)) <= valTol
    }

    // MARK: - Region Detection

    private func findRegions(mask: [Bool], width: Int, height: Int) -> [DetectedRegion] {
        var visited = [Bool](repeating: false, count: mask.count)
        var regions: [DetectedRegion] = []

        for y in 0..<height {
            for x in 0..<width {
                let idx = y * width + x
                if mask[idx] && !visited[idx] {
                    // Flood fill para encontrar bounds da região
                    var minX = x, maxX = x
                    var minY = y, maxY = y
                    var pixelCount = 0

                    var queue: [(Int, Int)] = [(x, y)]

                    while !queue.isEmpty {
                        let (cx, cy) = queue.removeFirst()
                        let cidx = cy * width + cx

                        guard cx >= 0 && cx < width && cy >= 0 && cy < height else { continue }
                        guard mask[cidx] && !visited[cidx] else { continue }

                        visited[cidx] = true
                        pixelCount += 1

                        minX = min(minX, cx)
                        maxX = max(maxX, cx)
                        minY = min(minY, cy)
                        maxY = max(maxY, cy)

                        // Adicionar vizinhos (4-connectivity)
                        queue.append((cx + 1, cy))
                        queue.append((cx - 1, cy))
                        queue.append((cx, cy + 1))
                        queue.append((cx, cy - 1))
                    }

                    // Adicionar apenas se região for significativa
                    let regionWidth = maxX - minX + 1
                    let regionHeight = maxY - minY + 1
                    let area = regionWidth * regionHeight

                    if area >= 25 {  // Mínimo 5x5
                        let density = Double(pixelCount) / Double(area)
                        regions.append(DetectedRegion(
                            x: minX,
                            y: minY,
                            width: regionWidth,
                            height: regionHeight,
                            confidence: min(max(density, 0), 1),
                            matchedColorIndex: 0
                        ))
                    }
                }
            }
        }

        return regions
    }
}
```

### 4.3 DetectionPlugin.swift

```swift
import Flutter

public class DetectionPlugin: NSObject, FlutterPlugin {
    private let detector = ColorDetector()

    public static func register(with registrar: FlutterPluginRegistrar) {
        let channel = FlutterMethodChannel(
            name: "arrowfinder/detection",
            binaryMessenger: registrar.messenger()
        )
        let instance = DetectionPlugin()
        registrar.addMethodCallDelegate(instance, channel: channel)
    }

    public func handle(_ call: FlutterMethodCall, result: @escaping FlutterResult) {
        switch call.method {
        case "configure", "start":
            handleConfigure(call, result: result)
        case "setSensitivity":
            handleSetSensitivity(call, result: result)
        case "processFrame":
            handleProcessFrame(call, result: result)
        case "stop":
            result(["status": "stopped"])
        default:
            result(FlutterMethodNotImplemented)
        }
    }

    // MARK: - Method Handlers

    private func handleConfigure(_ call: FlutterMethodCall, result: FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let colorsRaw = args["colors"] as? [[String: Any]] else {
            result(FlutterError(code: "CONFIG_ERROR",
                               message: "Invalid arguments",
                               details: nil))
            return
        }

        let colors = colorsRaw.compactMap { HSVColor(from: $0) }
        let sensitivity = (args["sensitivity"] as? NSNumber)?.floatValue ?? 0.5

        detector.configure(colors: colors, sensitivity: sensitivity)
        result(["status": "configured"])
    }

    private func handleSetSensitivity(_ call: FlutterMethodCall, result: FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let value = args["value"] as? NSNumber else {
            result(FlutterError(code: "INVALID_ARGS",
                               message: "Missing sensitivity value",
                               details: nil))
            return
        }

        detector.setSensitivity(value.floatValue)
        result(["status": "updated"])
    }

    private func handleProcessFrame(_ call: FlutterMethodCall, result: FlutterResult) {
        guard let args = call.arguments as? [String: Any],
              let width = args["width"] as? Int,
              let height = args["height"] as? Int,
              let yPlaneData = args["yPlane"] as? FlutterStandardTypedData,
              let uvPlaneData = args["uvPlane"] as? FlutterStandardTypedData else {
            result(FlutterError(code: "INVALID_FRAME",
                               message: "Invalid frame data",
                               details: nil))
            return
        }

        let startTime = CFAbsoluteTimeGetCurrent()

        // Converter YUV NV12 → RGB com 2x downsampling
        guard let rgbData = convertNV12ToRGB(
            yPlane: yPlaneData.data,
            uvPlane: uvPlaneData.data,
            width: width,
            height: height
        ) else {
            result(FlutterError(code: "CONVERSION_ERROR",
                               message: "Failed to convert YUV to RGB",
                               details: nil))
            return
        }

        // Processar detecção
        let outWidth = width / 2
        let outHeight = height / 2
        let regions = detector.processFrame(rgbData: rgbData, width: outWidth, height: outHeight)

        // Escalar coordenadas de volta para dimensões originais
        let scaleX = Float(width) / Float(outWidth)
        let scaleY = Float(height) / Float(outHeight)

        let scaledRegions = regions.map { region -> [String: Any] in
            return [
                "x": Int(Float(region.x) * scaleX),
                "y": Int(Float(region.y) * scaleY),
                "width": Int(Float(region.width) * scaleX),
                "height": Int(Float(region.height) * scaleY),
                "confidence": region.confidence,
                "matchedColorIndex": region.matchedColorIndex
            ]
        }

        let processingTime = (CFAbsoluteTimeGetCurrent() - startTime) * 1000

        result([
            "regions": scaledRegions,
            "processingTimeMs": Int(processingTime),
            "timestamp": Int(Date().timeIntervalSince1970 * 1000),
            "frameWidth": outWidth,
            "frameHeight": outHeight
        ])
    }

    // MARK: - YUV Conversion

    /// Converte NV12 (Y + UV interleaved) para RGB com 2x downsampling
    private func convertNV12ToRGB(yPlane: Data, uvPlane: Data,
                                   width: Int, height: Int) -> Data? {
        let outWidth = width / 2
        let outHeight = height / 2
        var rgbData = Data(count: outWidth * outHeight * 3)

        yPlane.withUnsafeBytes { yBytes in
            uvPlane.withUnsafeBytes { uvBytes in
                guard let yPtr = yBytes.baseAddress?.assumingMemoryBound(to: UInt8.self),
                      let uvPtr = uvBytes.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                    return
                }

                rgbData.withUnsafeMutableBytes { rgbBytes in
                    guard let rgbPtr = rgbBytes.baseAddress?.assumingMemoryBound(to: UInt8.self) else {
                        return
                    }

                    var outputIndex = 0

                    for j in stride(from: 0, to: height, by: 2) {
                        for i in stride(from: 0, to: width, by: 2) {
                            let yIndex = j * width + i
                            let uvIndex = (j / 2) * width + (i / 2) * 2

                            guard yIndex < yPlane.count,
                                  uvIndex + 1 < uvPlane.count else { continue }

                            // NV12: UV interleaved
                            let y = Int(yPtr[yIndex]) - 16
                            let u = Int(uvPtr[uvIndex]) - 128
                            let v = Int(uvPtr[uvIndex + 1]) - 128

                            // YUV → RGB
                            var r = Int(Float(y) * 1.164 + Float(v) * 1.596)
                            var g = Int(Float(y) * 1.164 - Float(u) * 0.392 - Float(v) * 0.813)
                            var b = Int(Float(y) * 1.164 + Float(u) * 2.017)

                            r = min(max(r, 0), 255)
                            g = min(max(g, 0), 255)
                            b = min(max(b, 0), 255)

                            rgbPtr[outputIndex] = UInt8(r)
                            rgbPtr[outputIndex + 1] = UInt8(g)
                            rgbPtr[outputIndex + 2] = UInt8(b)
                            outputIndex += 3
                        }
                    }
                }
            }
        }

        return rgbData
    }
}
```

### 4.4 Atualização AppDelegate.swift

```swift
import Flutter
import UIKit

@main
@objc class AppDelegate: FlutterAppDelegate {
    override func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]?
    ) -> Bool {
        GeneratedPluginRegistrant.register(with: self)

        // Registrar plugin de detecção
        if let registrar = self.registrar(forPlugin: "DetectionPlugin") {
            DetectionPlugin.register(with: registrar)
        }

        return super.application(application, didFinishLaunchingWithOptions: launchOptions)
    }
}
```

---

## 5. Ajuste na Interface Flutter

### 5.1 native_detector_impl.dart

Ajustar `processFrame` para enviar formato correto por plataforma:

```dart
import 'dart:io' show Platform;

Future<Map<String, dynamic>> processFrame(CameraImage image) async {
  final Map<String, dynamic> args;

  if (Platform.isAndroid) {
    // Android: 3 planes separados (YUV_420_888)
    args = {
      'width': image.width,
      'height': image.height,
      'yPlane': image.planes[0].bytes,
      'uPlane': image.planes[1].bytes,
      'vPlane': image.planes[2].bytes,
      'yRowStride': image.planes[0].bytesPerRow,
      'uvRowStride': image.planes[1].bytesPerRow,
      'uvPixelStride': image.planes[1].bytesPerPixel ?? 1,
    };
  } else {
    // iOS: 2 planes (Y + UV interleaved - NV12)
    args = {
      'width': image.width,
      'height': image.height,
      'yPlane': image.planes[0].bytes,
      'uvPlane': image.planes[1].bytes,
      'yRowStride': image.planes[0].bytesPerRow,
      'uvRowStride': image.planes[1].bytesPerRow,
    };
  }

  final result = await _methodChannel.invokeMethod<Map>('processFrame', args);
  return Map<String, dynamic>.from(result ?? {});
}
```

---

## 6. Testes Recomendados

### 6.1 Testes Unitários (Swift)

```swift
// DetectionTests.swift
import XCTest
@testable import Runner

class ColorDetectorTests: XCTestCase {
    var detector: ColorDetector!

    override func setUp() {
        detector = ColorDetector()
    }

    func testRgbToHsvRed() {
        // Vermelho puro: RGB(255, 0, 0) → HSV(0, 1, 1)
        let hsv = detector.rgbToHsv(r: 255, g: 0, b: 0)
        XCTAssertEqual(hsv.h, 0, accuracy: 1)
        XCTAssertEqual(hsv.s, 1, accuracy: 0.01)
        XCTAssertEqual(hsv.v, 1, accuracy: 0.01)
    }

    func testColorMatchWithTolerance() {
        detector.configure(colors: [HSVColor(h: 30, s: 0.9, v: 0.9)], sensitivity: 0.5)
        // Testar que laranja próximo é detectado
        // Testar que azul não é detectado
    }

    func testFindRegionsEmpty() {
        let mask = [Bool](repeating: false, count: 100)
        let regions = detector.findRegions(mask: mask, width: 10, height: 10)
        XCTAssertTrue(regions.isEmpty)
    }
}
```

### 6.2 Testes de Integração

1. **Configuração**: Verificar que `configure` aceita cores válidas
2. **Processamento**: Enviar frame sintético e verificar detecção
3. **Performance**: Medir tempo de `processFrame` (target: <66ms)

### 6.3 Testes de Device

| Teste | Device | Critério |
|-------|--------|----------|
| FPS médio | iPhone XR | >= 15 FPS |
| RAM | iPhone XR | <= 500MB |
| Latência | iPhone XR | <= 200ms |
| Rotação | iPhone XR | Funciona em todas orientações |
| Background | iPhone XR | Pausa/retoma corretamente |

---

## 7. Checklist de Implementação

- [ ] Criar diretório `ios/Runner/Detection/`
- [ ] Criar `Models.swift`
- [ ] Criar `ColorDetector.swift`
- [ ] Criar `DetectionPlugin.swift`
- [ ] Atualizar `AppDelegate.swift`
- [ ] Ajustar `native_detector_impl.dart` (plataforma-específico)
- [ ] Compilar e testar no simulador
- [ ] Testar no iPhone XR (device real)
- [ ] Validar performance >= 15 FPS
- [ ] Validar rotação de dispositivo
- [ ] Validar background handling

---

## 8. Referências

- [Flutter Platform Channels iOS](https://docs.flutter.dev/platform-integration/platform-channels)
- [Core Video Programming Guide](https://developer.apple.com/library/archive/documentation/GraphicsImaging/Conceptual/CoreVideo/CVProg_Intro/CVProg_Intro.html)
- [Accelerate Framework](https://developer.apple.com/documentation/accelerate)
- ADR-003: Camera Stream Architecture

---

*Design criado pelo Architect Agent*
