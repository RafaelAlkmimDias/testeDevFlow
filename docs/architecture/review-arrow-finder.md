# Architecture Review: Arrow Finder App

**Data:** 2026-01-15
**Revisor:** Architect Agent
**Documentos Analisados:**
- `docs/planning/prd-arrow-finder-mvp.md`
- `docs/planning/prd-arrow-finder-v2-ml.md`

---

## 1. Viabilidade Técnica

### Veredito: ✅ VIÁVEL (com ressalvas)

O MVP é tecnicamente viável, porém existem **desafios significativos** no processamento de imagem em tempo real que requerem decisões arquiteturais cuidadosas.

| Aspecto | Viabilidade | Observação |
|---------|-------------|------------|
| Flutter como stack | ✅ Viável | Adequado para o projeto |
| Detecção por cor | ⚠️ Viável com ressalvas | Performance é o desafio principal |
| Tempo real (>15 FPS) | ⚠️ Desafiador | Requer código nativo |
| Persistência local | ✅ Viável | Hive é adequado |
| Ads integration | ✅ Viável | google_mobile_ads é maduro |
| v2.0 com ML | ✅ Viável | TFLite Flutter funciona bem |

---

## 2. Análise da Stack Proposta

### 2.1 Flutter 3.x

**Avaliação: ✅ APROVADO**

| Aspecto | Análise |
|---------|---------|
| Cross-platform | Excelente - um codebase para iOS e Android |
| Performance UI | Muito boa - 60fps nativo |
| Câmera | Package `camera` oficial é robusto |
| Comunidade | Grande e ativa |
| Curva de aprendizado | Moderada se não conhece Dart |

**Riscos:**
- Processamento de imagem pesado em Dart pode ser lento
- Pode precisar de platform channels para código nativo

### 2.2 Riverpod (Estado)

**Avaliação: ✅ APROVADO**

| Aspecto | Análise |
|---------|---------|
| Type-safety | Excelente |
| Testabilidade | Excelente |
| Performance | Ótima (rebuild granular) |
| Documentação | Muito boa |

**Recomendação:** Usar Riverpod 2.x com code generation para melhor DX.

### 2.3 Hive (Persistência)

**Avaliação: ✅ APROVADO**

| Aspecto | Análise |
|---------|---------|
| Performance | Muito rápida para dados locais |
| Simplicidade | API simples |
| Tamanho | Leve |
| Adequação | Perfeito para perfis de cor |

**Alternativa considerada:** SharedPreferences (mais simples, mas menos flexível para objetos complexos).

### 2.4 Processamento de Imagem

**Avaliação: ⚠️ REQUER ATENÇÃO**

A stack proposta (`image` + `opencv_flutter`) tem limitações:

| Package | Problema |
|---------|----------|
| `image` (Dart puro) | Lento para processamento em tempo real |
| `opencv_flutter` | Binding incompleto, manutenção irregular |

**Recomendação:** Ver ADR-001 para decisão detalhada.

---

## 3. Análise do Algoritmo de Detecção

### 3.1 Fluxo Proposto

```
Frame da Câmera → Reduzir Resolução → Converter HSV →
Comparar com Perfil → Criar Máscara → Encontrar Contornos →
Desenhar Overlay
```

### 3.2 Pontos Críticos de Performance

| Etapa | Custo | Otimização |
|-------|-------|------------|
| Captura de frame | Baixo | Usar stream nativo |
| Redução de resolução | Médio | Fazer em código nativo |
| Conversão RGB→HSV | **Alto** | **Gargalo principal** |
| Comparação de cores | Médio | Paralelizável |
| Detecção de contornos | **Alto** | Operações morfológicas caras |
| Renderização overlay | Baixo | Flutter é eficiente |

### 3.3 Estimativa de Performance

**Cenário: Device médio (Snapdragon 665 / A12)**

| Abordagem | FPS Estimado | Viável? |
|-----------|--------------|---------|
| Dart puro (package `image`) | 3-5 FPS | ❌ Não |
| OpenCV via FFI | 15-25 FPS | ✅ Sim |
| Código nativo (Kotlin/Swift) | 25-30 FPS | ✅ Sim |
| GPU compute (RenderScript/Metal) | 30+ FPS | ✅ Sim (complexo) |

### 3.4 Recomendação

**Usar processamento nativo via Platform Channels** (ver ADR-002).

O package `image` do Dart é muito lento para tempo real. A conversão de um frame 640x480 de RGB para HSV leva ~100-200ms em Dart puro, inviabilizando 15 FPS.

---

## 4. Arquitetura Recomendada

### 4.1 Visão Geral

```
┌─────────────────────────────────────────────────────────────────┐
│                        ARROW FINDER                              │
├─────────────────────────────────────────────────────────────────┤
│                                                                  │
│  ┌────────────────────────────────────────────────────────────┐ │
│  │                      Flutter Layer                          │ │
│  │  ┌──────────┐  ┌──────────┐  ┌──────────┐  ┌────────────┐  │ │
│  │  │    UI    │  │ Riverpod │  │   Hive   │  │   Ads SDK  │  │ │
│  │  │  Screens │  │  State   │  │  Storage │  │   Banner   │  │ │
│  │  └────┬─────┘  └────┬─────┘  └────┬─────┘  └────────────┘  │ │
│  │       │             │             │                         │ │
│  │  ┌────┴─────────────┴─────────────┴──────────────────────┐ │ │
│  │  │              Detection Controller                      │ │ │
│  │  │  - Gerencia estado da detecção                        │ │ │
│  │  │  - Coordena câmera e processamento                    │ │ │
│  │  │  - Recebe resultados e atualiza UI                    │ │ │
│  │  └───────────────────────┬───────────────────────────────┘ │ │
│  └──────────────────────────┼───────────────────────────────── │ │
│                             │                                   │
│  ┌──────────────────────────┼────────────────────────────────┐ │
│  │                Platform Channel                            │ │
│  │              (Method Channel / Event Channel)              │ │
│  └──────────────────────────┼────────────────────────────────┘ │
│                             │                                   │
│  ┌──────────────────────────┼────────────────────────────────┐ │
│  │                   Native Layer                             │ │
│  │  ┌─────────────────┐  ┌─────────────────────────────────┐ │ │
│  │  │  Camera Native  │  │      Color Detector Native      │ │ │
│  │  │  (CameraX/AVF)  │  │  - RGB to HSV conversion        │ │ │
│  │  │                 │  │  - Color matching               │ │ │
│  │  │  Frame Stream   │──│  - Contour detection            │ │ │
│  │  │                 │  │  - Bounding box calculation     │ │ │
│  │  └─────────────────┘  └─────────────────────────────────┘ │ │
│  │                                                            │ │
│  │  Android: Kotlin + OpenCV Android SDK                      │ │
│  │  iOS: Swift + OpenCV iOS Framework                         │ │
│  └────────────────────────────────────────────────────────────┘ │
│                                                                  │
└─────────────────────────────────────────────────────────────────┘
```

### 4.2 Fluxo de Dados

```
┌─────────────┐
│   Câmera    │
│   Nativa    │
└──────┬──────┘
       │ Frame (YUV/BGRA)
       ▼
┌─────────────────────┐
│  Processador Nativo │
│  (Kotlin/Swift)     │
│                     │
│  1. Resize 640x480  │
│  2. RGB → HSV       │
│  3. Color mask      │
│  4. Find contours   │
│  5. Calc bboxes     │
└──────┬──────────────┘
       │ DetectionResult (JSON)
       │ {boxes: [{x,y,w,h,confidence}]}
       ▼
┌─────────────────────┐
│  Platform Channel   │
│  (Event Channel)    │
└──────┬──────────────┘
       │ Stream<DetectionResult>
       ▼
┌─────────────────────┐
│  Flutter Controller │
│  (Riverpod)         │
└──────┬──────────────┘
       │ State update
       ▼
┌─────────────────────┐
│  UI (CustomPaint)   │
│  Desenha overlay    │
└─────────────────────┘
```

### 4.3 Estrutura de Pastas Recomendada

```
arrow_finder/
├── lib/
│   ├── main.dart
│   ├── app/
│   │   ├── app.dart
│   │   └── router.dart
│   ├── features/
│   │   ├── onboarding/
│   │   │   ├── presentation/
│   │   │   └── widgets/
│   │   ├── profiles/
│   │   │   ├── data/
│   │   │   │   ├── models/
│   │   │   │   └── repositories/
│   │   │   ├── domain/
│   │   │   └── presentation/
│   │   └── detection/
│   │       ├── data/
│   │       │   └── native_detector.dart  # Platform channel
│   │       ├── domain/
│   │       │   └── detection_result.dart
│   │       └── presentation/
│   │           ├── detection_screen.dart
│   │           └── widgets/
│   │               └── detection_overlay.dart
│   ├── core/
│   │   ├── theme/
│   │   ├── utils/
│   │   └── widgets/
│   └── shared/
│       └── providers/
├── android/
│   └── app/src/main/kotlin/
│       └── com/arrowfinder/
│           ├── MainActivity.kt
│           └── detection/
│               ├── ColorDetector.kt
│               └── DetectionPlugin.kt
├── ios/
│   └── Runner/
│       └── Detection/
│           ├── ColorDetector.swift
│           └── DetectionPlugin.swift
└── test/
```

---

## 5. Estimativa de Esforço

### 5.1 MVP (v1.0)

| Story | Pontos PRD | Pontos Revisados | Justificativa |
|-------|------------|------------------|---------------|
| US-001 Onboarding | 3 | 3 | Simples, estimativa OK |
| US-002 Criar Perfil | 8 | 8 | Extração de cor é moderada |
| US-003 Detecção Tempo Real | 13 | **21** | Código nativo aumenta complexidade |
| US-004 Sensibilidade | 3 | 3 | Simples |
| US-005 Gerenciar Perfis | 5 | 5 | CRUD padrão |
| US-006 Ads | 3 | 3 | SDK bem documentado |

**Total Original:** 35 pontos
**Total Revisado:** 43 pontos (+23%)

### 5.2 Breakdown da US-003 (Detecção)

| Subtarefa | Pontos |
|-----------|--------|
| Setup Platform Channels | 3 |
| Camera integration (Android) | 3 |
| Camera integration (iOS) | 3 |
| Color detector (Android/Kotlin) | 5 |
| Color detector (iOS/Swift) | 5 |
| Flutter overlay rendering | 2 |

**Total: 21 pontos**

### 5.3 Esforço por Fase

| Fase | Esforço | Observação |
|------|---------|------------|
| Setup e Infra | 5 pts | Projeto, CI/CD, estrutura |
| Core Features | 16 pts | Perfis, persistência, UI |
| Detecção | 21 pts | **Fase mais complexa** |
| Polish e Ads | 6 pts | Ajustes finais |
| Beta e Lançamento | 5 pts | Testes, correções |

**Total: ~53 pontos**

### 5.4 Velocidade e Timeline

Assumindo velocidade de **8-10 pontos por sprint (2 semanas)**:

| Cenário | Sprints | Duração |
|---------|---------|---------|
| Otimista (10 pts/sprint) | 5-6 sprints | 10-12 semanas |
| Realista (8 pts/sprint) | 6-7 sprints | 12-14 semanas |
| Pessimista (6 pts/sprint) | 8-9 sprints | 16-18 semanas |

---

## 6. Riscos Técnicos

### 6.1 Matriz de Riscos

| Risco | Prob. | Impacto | Score | Mitigação |
|-------|-------|---------|-------|-----------|
| Performance nativa insuficiente | Média | Alto | 🔴 | Spike técnico antes de começar |
| Diferenças Android/iOS | Alta | Médio | 🟡 | Abstrair interface comum |
| OpenCV setup complexo | Média | Médio | 🟡 | Documentar processo |
| Memory leaks com câmera | Média | Alto | 🔴 | Profiling regular |
| Falsos positivos excessivos | Alta | Médio | 🟡 | Ajuste de sensibilidade |

### 6.2 Riscos Detalhados

#### R1: Performance Nativa Insuficiente
**Probabilidade:** Média
**Impacto:** Alto
**Descrição:** Mesmo com código nativo, devices antigos podem não atingir 15 FPS.
**Mitigação:**
1. Spike técnico de 2-3 dias no início
2. Testar em device mínimo (Galaxy A30) antes de prosseguir
3. Ter plano B: reduzir resolução de processamento

#### R2: Complexidade de Código Nativo
**Probabilidade:** Alta
**Impacto:** Médio
**Descrição:** Manter código em 3 linguagens (Dart, Kotlin, Swift) aumenta complexidade.
**Mitigação:**
1. Definir interface clara no Platform Channel
2. Código nativo mínimo (apenas processamento)
3. Testes automatizados em ambas plataformas

#### R3: OpenCV Setup
**Probabilidade:** Média
**Impacto:** Médio
**Descrição:** Integrar OpenCV em projeto Flutter pode ser trabalhoso.
**Mitigação:**
1. Documentar processo de setup
2. Considerar alternativa: processamento manual (sem OpenCV)
3. Usar CocoaPods (iOS) e Gradle (Android) para gerenciar

---

## 7. Decisões Arquiteturais Necessárias

### ADRs a Criar

| ID | Título | Status |
|----|--------|--------|
| ADR-001 | Abordagem de Processamento de Imagem | A criar |
| ADR-002 | Arquitetura de Detecção em Tempo Real | A criar |

---

## 8. Recomendações

### 8.1 Ações Imediatas

1. **Spike Técnico (3 dias)**
   - Criar PoC de detecção de cor em tempo real
   - Testar performance em device mínimo
   - Validar abordagem antes de comprometer

2. **Definir Contrato do Platform Channel**
   - Interface clara entre Flutter e nativo
   - Formato de dados (DetectionResult)
   - Eventos de lifecycle

3. **Setup OpenCV**
   - Configurar em projeto exemplo
   - Documentar processo para Android e iOS

### 8.2 Decisões Técnicas

| Decisão | Recomendação | Rationale |
|---------|--------------|-----------|
| Processamento | Código nativo | Dart puro é muito lento |
| OpenCV | Usar | Já tem funções otimizadas |
| Câmera | CameraX (Android) + AVFoundation (iOS) | APIs modernas |
| Comunicação | Event Channel | Stream contínuo de resultados |

### 8.3 Próximos Passos

1. ✅ Review de arquitetura (este documento)
2. 🔲 Criar ADR-001 e ADR-002
3. 🔲 Executar spike técnico
4. 🔲 Atualizar estimativas após spike
5. 🔲 Iniciar desenvolvimento com @builder

---

## 9. Conclusão

O projeto **Arrow Finder** é **tecnicamente viável**, porém requer:

1. **Código nativo** para processamento de imagem (não apenas Dart)
2. **Spike técnico** para validar performance antes de comprometer
3. **Esforço ~23% maior** que estimativa original
4. **Atenção especial** à US-003 (detecção em tempo real)

**Recomendação:** ✅ **PROSSEGUIR** com o desenvolvimento, iniciando pelo spike técnico.

---

*Review realizado pelo Architect Agent*
