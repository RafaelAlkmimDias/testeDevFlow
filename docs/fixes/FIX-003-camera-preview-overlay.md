# FIX-003: Adicionar Preview de Câmera com Overlay de Detecção

**Data:** 2026-01-28
**Arquivos:** `arrow_finder_spike/lib/main.dart`, `arrow_finder_spike/pubspec.yaml`
**Tipo:** Feature / Melhoria de UX

## Problema

Não era possível visualizar o que a câmera estava capturando nem onde as detecções estavam ocorrendo. O usuário só via números e coordenadas textuais das regiões detectadas.

## Solução

Adicionado preview da câmera em tempo real com overlay visual das detecções.

### Dependência Adicionada

```yaml
# pubspec.yaml
camera: ^0.11.0+2
```

### Mudanças na Arquitetura

**Antes:**
- Tela com cards de status, métricas e lista textual de regiões
- Detecção rodava em background sem feedback visual

**Depois:**
- Layout dividido: 60% câmera (topo) + 40% controles (base)
- Preview da câmera usando `CameraPreview` widget
- Overlay com `CustomPaint` desenhando retângulos verdes nas regiões detectadas
- Badges de FPS e contagem de detecções sobrepostos ao preview

### Componentes Adicionados

1. **`CameraController`** - Gerencia preview da câmera (pacote `camera`)
2. **`DetectionOverlayPainter`** - CustomPainter que desenha:
   - Retângulos verdes ao redor das regiões detectadas
   - Labels com % de confiança acima de cada retângulo
3. **Badges informativos** - FPS (esquerda) e contagem (direita)

### Fluxo de Dados

```
┌─────────────────────────────────────────────────┐
│  Camera Package (preview)                        │
│  └─> CameraPreview widget (visual)              │
├─────────────────────────────────────────────────┤
│  DetectionPlugin (nativo)                        │
│  └─> EventChannel                               │
│      └─> DetectionResult                        │
│          └─> DetectionOverlayPainter (overlay)  │
└─────────────────────────────────────────────────┘
```

### Observação Técnica

Atualmente há duas instâncias de câmera rodando:
1. `camera` package - para exibir preview
2. `DetectionPlugin` nativo - para processar frames

Isso é intencional para o spike. Em produção, deve-se unificar usando uma única fonte de frames.

## Código Relevante

**Inicialização da câmera:**
```dart
Future<void> _initializeCamera() async {
  final backCamera = _cameras.firstWhere(
    (c) => c.lensDirection == CameraLensDirection.back,
    orElse: () => _cameras.first,
  );
  _cameraController = CameraController(
    backCamera,
    ResolutionPreset.medium,
    enableAudio: false,
  );
  await _cameraController!.initialize();
}
```

**Overlay de detecção:**
```dart
class DetectionOverlayPainter extends CustomPainter {
  @override
  void paint(Canvas canvas, Size size) {
    final scaleX = size.width / frameWidth;
    final scaleY = size.height / frameHeight;

    for (final region in regions) {
      final rect = Rect.fromLTWH(
        region.x * scaleX,
        region.y * scaleY,
        region.width * scaleX,
        region.height * scaleY,
      );
      canvas.drawRect(rect, paint);
    }
  }
}
```

## Validação

```bash
flutter pub get
flutter analyze  # No issues found!
flutter run
```

## Screenshots

Layout da nova interface:
```
┌────────────────────────┐
│ [FPS]     [X detectados]│
│                        │
│    CAMERA PREVIEW      │
│    ┌──────┐            │
│    │ 85%  │ ← overlay  │
│    └──────┘            │
│                        │
├────────────────────────┤
│ ✓ Camera: OK           │
│ Sensibilidade: ═══●═ 50%│
│ [Laranja][Vermelho]... │
│ [  Iniciar Detecção  ] │
└────────────────────────┘
```
