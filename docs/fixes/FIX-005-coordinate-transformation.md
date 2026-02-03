# FIX-005: Transformação de Coordenadas do Overlay de Detecção

**Data:** 2026-01-28
**Arquivo:** `arrow_finder_spike/lib/main.dart`
**Tipo:** Bug Fix
**Severidade:** Alto

## Problema

Os quadrados de detecção apareciam espelhados em relação ao centro da tela:
- Objeto embaixo → marcação em cima
- Objeto à esquerda → marcação à direita
- Objeto no centro → marcação correta

## Causa Raiz

**Orientação do sensor da câmera.** Em dispositivos Android, o sensor da câmera traseira tipicamente tem orientação de 90°. Isso significa:

1. O sensor captura frames em landscape (ex: 640x480)
2. O preview é exibido em portrait (rotacionado pelo Flutter)
3. As coordenadas de detecção são do frame raw (landscape)
4. Precisam ser transformadas para o sistema de coordenadas do preview (portrait)

A transformação inicial estava incorreta, resultando em espelhamento.

## Solução

Corrigida a fórmula de transformação para `sensorOrientation == 90`:

**Antes (incorreto):**
```dart
x = region.y.toDouble();
y = (frameWidth - region.x - region.width).toDouble();
```

**Depois (correto):**
```dart
x = (frameHeight - region.y - region.height).toDouble();
y = region.x.toDouble();
```

## Explicação Visual

```
Frame Raw (landscape 640x480):        Preview (portrait 480x640):
┌────────────────────────┐            ┌──────────────┐
│                        │            │              │
│    ■ objeto            │  rotate    │              │
│    (x,y)               │  ──────►   │      ■       │
│                        │   90° CCW  │   (x',y')    │
└────────────────────────┘            │              │
     frameWidth                       └──────────────┘
                                         frameHeight

Transformação para 90°:
x' = frameHeight - y - height
y' = x
w' = height (original)
h' = width (original)
```

## Código Completo da Transformação

```dart
if (sensorOrientation == 90) {
  // Para sensor 90°: rotaciona e ajusta sistema de coordenadas
  x = (frameHeight - region.y - region.height).toDouble();
  y = region.x.toDouble();
  w = region.height.toDouble();
  h = region.width.toDouble();

  // Escala para tamanho do display (dimensões trocadas pela rotação)
  final scaleX = size.width / frameHeight;
  final scaleY = size.height / frameWidth;
  x *= scaleX;
  y *= scaleY;
  w *= scaleX;
  h *= scaleY;
} else if (sensorOrientation == 270) {
  // Para sensor 270°
  x = region.y.toDouble();
  y = (frameWidth - region.x - region.width).toDouble();
  w = region.height.toDouble();
  h = region.width.toDouble();
  // ... escala similar
}
```

## Validação

```bash
flutter analyze  # No issues found!
flutter build apk --debug  # Build successful
```

Teste manual:
1. Apontar câmera para objeto colorido
2. Verificar que quadrado verde aparece sobre o objeto
3. Mover objeto para cantos da tela e verificar alinhamento
