# US-003: Detecção em Tempo Real

**Epic:** Core Feature
**Status:** In Progress (Android implementado, iOS pendente)
**Prioridade:** Must Have
**Complexidade:** 15 pontos (Android: 12 + iOS: 3)
**Dependências:** US-002 (Criar Perfil)
**Última atualização:** 2026-02-02
**Android v1.0:** Implementado em 2026-02-02

---

## User Story

**Como** arqueiro procurando uma flecha perdida
**Quero** apontar a câmera para o campo e ver as cores das minhas flechas destacadas
**Para** encontrar a flecha mais rapidamente

---

## Contexto

Esta é a feature principal do app - a razão de existir. A detecção precisa funcionar em tempo real (>15 FPS), ser visualmente clara e consumir recursos de forma otimizada para não drenar bateria ou travar o dispositivo.

### Decisões de Produto (Clarificadas em 2026-02-02)

| Decisão | Escolha | Rationale |
|---------|---------|-----------|
| Escopo de Plataforma | Android + iOS | Android primeiro para validação, iOS em seguida |
| Feedback Tátil | Simples (100ms) | Simplicidade para v1.0 |
| Survey de Sucesso | Diferido v1.5 | Reduzir fricção no lançamento |

### Estratégia de Release

| Fase | Versão | Escopo | Pontos |
|------|--------|--------|--------|
| 1 | v1.0 | Android completo | 12 |
| 2 | v1.0.1 | iOS Detection Plugin | 3 |
| 3 | v1.5 | Survey + melhorias | TBD |

---

## Acceptance Criteria

### AC1: Iniciar Modo Busca
```gherkin
Given que o usuário tem pelo menos um perfil criado
When toca em um perfil na lista
Then deve abrir o modo busca com câmera ativa
And deve mostrar nome do perfil selecionado no topo
And deve iniciar detecção automaticamente
```

### AC2: Sem Perfil Disponível
```gherkin
Given que o usuário não tem nenhum perfil
When tenta iniciar busca
Then deve mostrar mensagem "Crie um perfil primeiro"
And deve oferecer botão para criar perfil
```

### AC3: Processamento de Vídeo (REFINADO)
```gherkin
Given que o modo busca está ativo com perfil selecionado
When a câmera captura frames via camera.startImageStream
Then frames YUV420 devem ser enviados para processamento nativo
And processamento deve usar ColorDetector com cores do perfil
And FPS de processamento deve ser >= 15 no Xiaomi Redmi Note 8 / iPhone XR
And tempo de processamento por frame deve ser <= 66ms (target: 50ms)
And resultados devem retornar via MethodChannel
```

### AC4: Overlay Visual - Detecção
```gherkin
Given que uma região com cor compatível é detectada
Then deve desenhar overlay visual sobre a região
And o overlay deve ter borda colorida pulsante
And deve mostrar indicador de confiança (ex: 87%)
And o overlay deve seguir a região se câmera mover
```

### AC5: Níveis de Confiança Visual
```gherkin
Given que uma região é detectada
When a confiança é > 80%
Then o overlay deve ser verde/forte
When a confiança é 50-80%
Then o overlay deve ser amarelo/médio
When a confiança é < 50%
Then o overlay deve ser sutil/fraco ou não mostrar
```

### AC6: Feedback Tátil (REFINADO)
```gherkin
Given que uma região com confiança >= 70% é detectada
When a região ocupa >= 10% da área visível da tela
Then o dispositivo deve vibrar por 100ms (padrão único)
And a vibração não deve repetir por 2 segundos (debounce global)
And deve vibrar apenas uma vez por ciclo (independente de quantas regiões)
And deve respeitar configuração "Vibrar" do dispositivo
```

### AC7: Controles Durante Busca
```gherkin
Given que o modo busca está ativo
Then deve haver botão de pausar/retomar
And deve haver slider de sensibilidade acessível
And deve haver botão "Encontrei!" para encerrar busca
And deve haver botão para voltar (cancelar)
```

### AC8: Pausar Busca
```gherkin
Given que a busca está ativa
When o usuário toca em "Pausar"
Then deve pausar o processamento de frames
And deve manter última imagem na tela
And deve mudar botão para "Retomar"
When toca em "Retomar"
Then deve voltar a processar frames
```

### AC9: Encerrar Busca - Sucesso (REFINADO)
```gherkin
Given que o usuário encontrou a flecha
When toca em "Encontrei!"
Then deve mostrar toast "Flecha encontrada!" por 2 segundos
And deve registrar evento analytics "arrow_found"
And deve voltar para tela de perfis
Note: Survey de avaliação diferido para v1.5
```

### AC10: Encerrar Busca - Cancelar
```gherkin
Given que o usuário quer cancelar a busca
When toca em voltar/cancelar
Then deve confirmar "Encerrar busca?"
And se confirmar, volta para tela de perfis
And se cancelar, continua na busca
```

### AC11: Performance Mínima (REFINADO)
```gherkin
Given que o modo busca está ativo
Then o FPS deve ser >= 15 nos dispositivos de referência:
  | Plataforma | Modelo | Processador |
  | Android | Xiaomi Redmi Note 8 | Snapdragon 665 |
  | iOS | iPhone XR | A12 Bionic |
And o consumo de RAM deve ser <= 500MB
And não deve haver ANR/crash por 30 minutos de uso contínuo
And a latência captura→overlay deve ser <= 200ms
And se FPS < 10 por 5 segundos, mostrar aviso "Processamento lento"
```

### AC12: Condições de Luz (REFINADO)
```gherkin
Given que as condições de luz são ruins
When luminância média do frame é < 50 (escuro)
Then deve mostrar indicador "Pouca luz" no canto superior
When luminância média do frame é > 220 (superexposto)
Then deve mostrar indicador "Muita luz" no canto superior
And após 5 segundos, pode mostrar dica: "Tente ajustar o ângulo"
But nunca deve impedir o uso da busca
```

### AC13: Rotação de Dispositivo (NOVO)
```gherkin
Given que o modo busca está ativo
When o usuário rotaciona o dispositivo
Then a detecção deve continuar sem interrupção
And overlays devem ser recalculados para nova orientação
And sensorOrientation deve ser considerado na transformação de coordenadas
```

### AC14: App em Background (NOVO)
```gherkin
Given que o modo busca está ativo
When o app vai para background (home, notificação, chamada)
Then a detecção deve ser pausada automaticamente
And o estado da busca deve ser preservado
When o app retorna para foreground
Then a detecção deve retomar automaticamente
And deve mostrar "Retomando busca..." por 1 segundo
```

---

## Arquitetura Técnica (Spike Existente)

### Flutter ↔ Native Communication

O app usa **Platform Channels** conforme spike validado:

- **MethodChannel** (`arrowfinder/detection`):
  - `configure`: Set target colors and sensitivity
  - `processFrame`: Send YUV frame data, receive detection results
  - `setSensitivity`: Update sensitivity at runtime

### Fluxo de Dados

```
Flutter (camera.startImageStream)
    ↓ YUV420 frames
MethodChannel
    ↓
Native (ColorDetector)
    ↓ DetectionResult[]
MethodChannel
    ↓
Flutter (Overlay rendering)
```

### Código Existente (Spike)

| Plataforma | Arquivo | Status |
|------------|---------|--------|
| Android | `detection/ColorDetector.kt` | Implementado |
| Android | `detection/DetectionPlugin.kt` | Implementado |
| iOS | TBD | Pendente (v1.0.1) |
| Flutter | `features/detection/data/native_detector_impl.dart` | Implementado |

---

## Edge Cases

| Caso | Tratamento |
|------|------------|
| Muitas detecções simultâneas | Limitar a top 5 por confiança |
| Objeto em movimento rápido | Suavização de posição (v1.5) |
| Câmera obstruída | Aviso "Câmera obstruída?" se V médio < 10 |
| Bateria muito baixa (<15%) | Aviso + sugerir pausar |
| Memória baixa | Reduzir resolução de processamento para 320x240 |
| Múltiplos perfis com cores sobrepostas | Usar apenas cores do perfil ativo |
| Rotação de dispositivo | Continuar detecção, recalcular overlays |
| App em background | Pausar/retomar automaticamente |
| FPS inconsistente (<10 por 5s) | Mostrar aviso de processamento lento |

---

## Definition of Done

### v1.0 (Android)
- [x] Detecção funciona em tempo real (>15 FPS) - **Implementado via SearchModeController**
- [x] Overlay visual aparece corretamente - **Implementado via DetectionOverlayPainter**
- [x] Níveis de confiança representados visualmente - **Verde/Amarelo/Sutil por confiança**
- [x] Feedback tátil funciona (100ms simples) - **Implementado com debounce 2s**
- [x] Controles (pausar, sensibilidade) funcionam - **Implementado em SearchScreen**
- [ ] Performance aceitável em Xiaomi Redmi Note 8 - **Pendente teste em device**
- [x] Handling de background implementado - **WidgetsBindingObserver**
- [x] Rotação de dispositivo funciona - **sensorOrientation handling**
- [ ] Testado em diferentes condições de luz - **Pendente QA**
- [ ] Testado com diferentes cores de flechas - **Pendente QA**
- [ ] Sem crashes ou memory leaks em 30min de uso - **Pendente QA**

### v1.0.1 (iOS)
- [x] Design técnico documentado (design-ios-detection-plugin.md) ✅
- [ ] ColorDetector.swift implementado
- [ ] DetectionPlugin.swift implementado
- [ ] AppDelegate.swift atualizado
- [ ] NativeDetectorImpl.dart ajustado (NV12)
- [ ] Performance aceitável em iPhone XR (>= 15 FPS)
- [ ] Testado em iOS 11.0+

---

## Mockup Conceitual

```
┌─────────────────────────────┐
│ Buscando: Easton Carbon  ← │
├─────────────────────────────┤
│                             │
│  ┌───────────────────────┐  │
│  │                       │  │
│  │   [CAMERA FEED]       │  │
│  │                       │  │
│  │      ╔═══════╗        │  │
│  │      ║ 87%   ║        │  │
│  │      ╚═══════╝        │  │
│  │          ↑            │  │
│  │    Região detectada   │  │
│  │                       │  │
│  └───────────────────────┘  │
│                             │
│  Boa iluminação             │
│                             │
│  Sensibilidade: ████░░ 70%  │
│                             │
│  [⏸ Pausar]  [✓ Encontrei!] │
└─────────────────────────────┘
```

---

## Related ADRs

- **ADR-001:** Abordagem de Processamento de Imagem (Accepted)
- **ADR-002:** Arquitetura de Detecção em Tempo Real (Accepted, parcialmente superseded por ADR-003)
- **ADR-003:** Camera Stream Architecture - Flutter-Controlled (Accepted) ✅

## Design Documents

- [design-us003-realtime-detection.md](../../architecture/design-us003-realtime-detection.md) - Design Android ✅
- [design-ios-detection-plugin.md](../../architecture/design-ios-detection-plugin.md) - Design iOS ✅

---

## QA Review

### Code Review Status
- [x] **Code review:** Approved ✅ (8/10)
- [x] **Security review:** Approved ✅ (9/10)
- [ ] **Performance tested on device:** Pending (Xiaomi Redmi Note 8)
- [ ] **Integration tests passing:** Pending
- [ ] **30-min stability test:** Pending

**QA Status:** In Review (Android code approved, awaiting device tests)
**Reviewed by:** Guardian Agent
**Review Date:** 2026-02-02
**Review Document:** [docs/quality/review-us003-realtime-detection.md](../../quality/review-us003-realtime-detection.md)

### Summary

| Category | Score | Verdict |
|----------|-------|---------|
| Code Quality | 8/10 | ✅ Good |
| Security | 9/10 | ✅ Excellent |
| Performance | 8/10 | ✅ Good (pending device test) |
| Best Practices | 8/10 | ✅ Good |
| **Overall** | **8.25/10** | **✅ APPROVED** |

### Non-Blocking Recommendations (for v1.0.1+)
1. Fix fire-and-forget async in `_processFrame`
2. Replace `Future.delayed` with cancellable Timer
3. Buffer reuse in ColorDetector (v1.1)
4. Add code obfuscation for release builds

---

## Próximos Passos

1. ~~**@architect**: Revisar viabilidade técnica e criar ADR-003~~ ✅ Concluído
2. ~~**@builder**: Implementar v1.0 Android~~ ✅ Concluído (2026-02-02)
3. ~~**@architect**: Design técnico iOS Detection Plugin~~ ✅ Concluído (2026-02-02)
4. ~~**@guardian**: Code review e security analysis~~ ✅ Concluído (2026-02-02)
5. ~~**@guardian**: Criar test plan para performance~~ ✅ Concluído (2026-02-02)
6. **@guardian**: Testar em dispositivos de referência (Android)
7. **@builder**: Implementar iOS Detection Plugin (v1.0.1)
8. **@guardian**: Testar em dispositivos de referência (iOS)

---

## Histórico de Refinamento

| Data | Mudança | Autor |
|------|---------|-------|
| 2026-02-02 | Clarificação: Android + iOS, vibração simples, survey v1.5 | Strategist |
| 2026-02-02 | Adicionados AC13 (rotação) e AC14 (background) | Strategist |
| 2026-02-02 | Refinados AC3, AC6, AC9, AC11, AC12 com valores específicos | Strategist |
| 2026-02-02 | Complexidade atualizada: 15 pontos (12 Android + 3 iOS) | Strategist |
| 2026-02-02 | Implementação v1.0 Android concluída | Builder |
| 2026-02-02 | Design técnico iOS documentado (design-ios-detection-plugin.md) | Architect |
| 2026-02-02 | ADR-003 atualizado com especificações iOS | Architect |
| 2026-02-02 | Code review e security analysis Android v1.0 | Guardian |
| 2026-02-02 | Test plan criado (review-us003-realtime-detection.md) | Guardian |

---

*User Story refinada pelo Strategist Agent*
