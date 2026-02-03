# CLAUDE.md

This file provides guidance to Claude Code (claude.ai/code) when working with code in this repository.

## Project Overview

Arrow Finder Spike - A Flutter mobile app for real-time color detection using device camera. Targets iOS and Android platforms. Uses native Camera2 API (Android) and platform channels for Flutter-native communication.

## Commands

```bash
# Install dependencies
cd arrow_finder_spike && flutter pub get

# Run on connected device
cd arrow_finder_spike && flutter run

# Run on specific platform
cd arrow_finder_spike && flutter run -d android
cd arrow_finder_spike && flutter run -d ios

# Analyze code (linting)
cd arrow_finder_spike && flutter analyze

# Run tests
cd arrow_finder_spike && flutter test

# Build APK
cd arrow_finder_spike && flutter build apk --debug
cd arrow_finder_spike && flutter build apk --release

# Build iOS (requires Xcode)
cd arrow_finder_spike && flutter build ios
```

## Architecture

### Flutter ↔ Native Communication

The app uses a unified camera approach with Flutter Platform Channels:

- **MethodChannel** (`arrowfinder/detection`):
  - `configure`: Set target colors and sensitivity
  - `processFrame`: Send YUV frame data, receive detection results
  - `setSensitivity`: Update sensitivity at runtime

Flutter captures frames via `camera` package's `startImageStream` and sends them to native for processing.

### Key Components

**Flutter Layer** (`arrow_finder_spike/lib/`):
- `main.dart` - UI with detection controls and performance metrics
- `features/detection/domain/models.dart` - Domain models (TargetHSVColor, ColorProfile, DetectionResult)
- `features/detection/data/native_detector.dart` - Abstract interface for detection
- `features/detection/data/native_detector_impl.dart` - Platform channel implementation

**Android Native** (`arrow_finder_spike/android/app/src/main/kotlin/com/arrowfinder/arrow_finder_spike/`):
- `detection/DetectionPlugin.kt` - Camera2 API integration, YUV→Bitmap conversion, frame processing
- `detection/ColorDetector.kt` - HSV color detection algorithm

### Data Flow

1. Flutter camera captures frames via `startImageStream`
2. Frames sent to native via MethodChannel (YUV planes + metadata)
3. Native converts YUV→RGB with 2x downsampling
4. ColorDetector processes for color matches
5. Results returned synchronously as DetectionResult

### Performance Constraints

- Frame processing capped at ~20 FPS (`minProcessInterval = 50ms`)
- Target: >15 FPS average, <66ms per frame
- Processing runs on background coroutine scope

## Tech Stack

- Flutter/Dart (SDK ^3.10.3)
- Packages: `camera` (preview), `permission_handler`
- Android: Kotlin, Camera2 API, Coroutines
- iOS: Swift (detection not yet implemented)
- Min SDK: Android 24 / iOS 11.0

## Development Guidelines

**Sempre documente as mudanças.** Após implementar correções ou features:

1. Crie um arquivo em `docs/fixes/FIX-XXX-descricao.md` com:
   - Data e arquivos alterados
   - Problema e causa raiz
   - Solução implementada
   - Código relevante (antes/depois)

2. Atualize este `CLAUDE.md` se a mudança afetar arquitetura ou fluxos principais

## Documentation Structure

- `docs/fixes/` - Correções pontuais (FIX-XXX-descricao.md)
- `docs/decisions/` - Architecture Decision Records (ADR)
- `docs/architecture/` - Documentação de arquitetura
- `docs/planning/` - PRDs e User Stories

## DevFlow Agents

This project uses DevFlow agents for development workflow. Available commands:

- `/devflow-status` - Project status
- `/devflow-help` - Agent guide
- Agents: strategist, architect, builder, guardian, chronicler
