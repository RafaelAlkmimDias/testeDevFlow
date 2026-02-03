# QA Test Plan: US-002 Performance Validation

**Document ID:** QA-TP-US002-PERF-001
**Created:** 2026-02-02
**Author:** Guardian Agent
**Status:** Ready for Execution
**Story:** US-002 - Criar Perfil de Cores via Foto
**ADR:** ADR-004 (Decision D28 - Instrumentação de Performance)

---

## 1. Executive Summary

Este documento define o plano de testes para validar o requisito de performance da US-002:
- **Target:** Processamento de imagem < 3 segundos
- **Escopo:** Apenas processamento de imagem (não inclui UI)
- **Dispositivos:** Xiaomi Redmi Note 8 (Android) / iPhone XR (iOS)

---

## 2. Scope & Requirements

### 2.1 Requirement Definition

| Parâmetro | Valor |
|-----------|-------|
| **Métrica** | `image_processing_time` |
| **Target** | < 3000ms (3 segundos) |
| **Resolução da Foto** | Full HD (1920x1080) |
| **Memória** | Não considerada (qualquer estado) |
| **Throttling** | Não considerado |

### 2.2 What Is Measured

O tempo de **3 segundos** mede o tempo dentro do método `ColorExtractionService.extractFromBytes()`:

**Inclui:**
- Decodificação da imagem via `ui.instantiateImageCodec()`
- Conversão para ByteData via `image.toByteData()`
- Extração de pixels da região selecionada
- Cálculo da cor média HSV (média circular)
- Compensação de iluminação (se aplicável)
- Conversão HSV → RGB

**Não Inclui:**
- Tempo de UI (animações, feedback visual)
- Renderização do chip de cor
- Salvamento em memória/persistência
- Tempo de resposta ao tap do usuário

### 2.3 Instrumentation

O código foi instrumentado em `color_extraction_service.dart:81-161`:

```dart
// D28: Instrumentação de performance (apenas em debug)
final Stopwatch? stopwatch = kDebugMode ? (Stopwatch()..start()) : null;

// ... processamento ...

// D28: Log de performance (apenas em debug)
if (kDebugMode && stopwatch != null) {
  stopwatch.stop();
  final elapsedMs = stopwatch.elapsedMilliseconds;
  final status = elapsedMs < 3000 ? '✅' : '⚠️';
  debugPrint('🎨 Image processing: ${elapsedMs}ms $status (target: <3000ms)');
}
```

**Saída de log esperada:**
```
🎨 Image processing: 847ms ✅ (target: <3000ms)
```

---

## 3. Test Devices

### 3.1 Reference Devices (Required)

| Platform | Model | Processor | RAM | Justification |
|----------|-------|-----------|-----|---------------|
| **Android** | Xiaomi Redmi Note 8 | Snapdragon 665 | 4GB | Smartphone SD665 mais vendido no Brasil (2020) |
| **iOS** | iPhone XR | A12 Bionic | 3GB | Baseline iOS conforme spec original |

### 3.2 Alternative Devices (If Reference Unavailable)

| Platform | Alternative | Notes |
|----------|-------------|-------|
| Android | Motorola Moto G8 (SD665, 4GB) | Mesmo processador do reference |
| Android | Samsung Galaxy A52 (SD720G, 6GB) | Ligeiramente melhor |
| iOS | iPhone 11 (A13, 4GB) | Ligeiramente melhor |

### 3.3 Test Environment Setup

1. **Build Configuration:** Debug mode (para logs de performance)
2. **App State:** App recém-iniciado (cold start)
3. **Background Apps:** Fechar todos os apps em segundo plano
4. **Battery:** > 50% para evitar power saving mode
5. **Storage:** > 500MB livres

---

## 4. Test Scenarios

### 4.1 TC-PERF-001: Extração Simples

**Objetivo:** Validar tempo de extração de uma cor única

```gherkin
Scenario: Extração de cor dentro do target
  Given app instalado em modo debug
  And dispositivo de referência (Redmi Note 8 ou iPhone XR)
  And app recém-iniciado (cold start)

  When captura foto em Full HD (1920x1080)
  And posiciona região sobre cor sólida
  And toca em "Extrair Cor"

  Then log deve mostrar: "🎨 Image processing: XXXms"
  And XXX deve ser < 3000
  And XXX deve mostrar ✅ (não ⚠️)
```

**Dados de entrada:**
- Foto de objeto com cor sólida (ex: papel colorido)
- Resolução: 1920x1080
- Região de seleção: centralizada

**Critério de aceite:**
- PASS: `elapsedMs < 3000`
- FAIL: `elapsedMs >= 3000`

### 4.2 TC-PERF-002: Extrações Consecutivas

**Objetivo:** Verificar que extrações consecutivas não degradam performance

```gherkin
Scenario: Múltiplas extrações sem degradação
  Given que o usuário já extraiu 4 cores no perfil

  When captura nova foto Full HD
  And extrai a 5ª cor

  Then tempo de extração deve permanecer < 3000ms
  And não deve haver degradação progressiva
```

**Procedimento:**
1. Extrair 5 cores consecutivas (máximo permitido)
2. Registrar tempo de cada extração
3. Verificar que todas são < 3000ms
4. Verificar que não há tendência de aumento

**Critério de aceite:**
- PASS: Todas as 5 extrações < 3000ms
- FAIL: Qualquer extração >= 3000ms

### 4.3 TC-PERF-003: Condições de Iluminação Variadas

**Objetivo:** Verificar que compensação de iluminação não impacta significativamente

```gherkin
Scenario: Extração com compensação de iluminação
  Given foto em condição de sombra (V < 40%)
  Or foto superexposta (V > 90% e S < 20%)

  When toca em "Extrair Cor"

  Then compensação não deve adicionar mais que 200ms
  And tempo total ainda deve ser < 3000ms
```

**Dados de entrada:**
1. Foto em ambiente escuro/sombra (V < 40%)
2. Foto superexposta (luz forte, V > 90%, S < 20%)
3. Foto em luz natural ideal (baseline)

**Critério de aceite:**
- PASS: Compensação adiciona < 200ms ao baseline
- FAIL: Compensação adiciona >= 200ms

### 4.4 TC-PERF-004: Cores Acromáticas

**Objetivo:** Verificar que cores preto/branco/cinza não impactam performance

```gherkin
Scenario: Extração de cores acromáticas
  Given foto com cor preta (V < 20%)
  Or foto com cor branca (V > 85%, S < 15%)
  Or foto com cor cinza (S < 15%, 20% <= V <= 85%)

  When toca em "Extrair Cor"

  Then tempo deve ser < 3000ms
  And log deve mostrar flag acromática corretamente
```

---

## 5. Test Execution Procedure

### 5.1 Pre-Requisites

- [ ] Device de referência disponível e carregado
- [ ] App instalado em modo debug
- [ ] ADB/Xcode configurado para captura de logs
- [ ] Template de report preparado

### 5.2 Step-by-Step Procedure

**Setup (antes de cada sessão):**
1. Reiniciar o dispositivo (clean state)
2. Fechar todos os apps em segundo plano
3. Conectar via USB para captura de logs
4. Iniciar captura de logs: `adb logcat | grep "Image processing"`
5. Abrir o app Arrow Finder

**Para cada teste:**
1. Navegar para "Novo Perfil"
2. Passar pelas dicas de captura
3. Capturar foto conforme cenário
4. Posicionar região sobre a cor
5. Tocar em "Extrair Cor"
6. Registrar tempo do log
7. Capturar screenshot do log
8. Repetir 3 vezes para média

### 5.3 Log Capture Commands

**Android (ADB):**
```bash
# Filtrar apenas logs de performance
adb logcat | grep "🎨 Image processing"

# Ou salvar em arquivo
adb logcat | grep "🎨 Image processing" > perf_logs_$(date +%Y%m%d_%H%M%S).txt
```

**iOS (Xcode Console):**
1. Abrir Xcode
2. Window > Devices and Simulators
3. Selecionar device
4. Open Console
5. Filtrar: "Image processing"

---

## 6. Test Data

### 6.1 Recommended Test Images

| ID | Descrição | Cor | Condição |
|----|-----------|-----|----------|
| IMG-001 | Papel vermelho | H:0°, S:100%, V:100% | Luz natural |
| IMG-002 | Papel verde | H:120°, S:100%, V:100% | Luz natural |
| IMG-003 | Papel azul | H:240°, S:100%, V:100% | Luz natural |
| IMG-004 | Papel preto | V < 20% | Ambiente escuro |
| IMG-005 | Papel branco | V > 85%, S < 15% | Luz forte |
| IMG-006 | Papel cinza | S < 15%, 40% < V < 60% | Luz média |
| IMG-007 | Pena real | Cor variada | Luz natural |

### 6.2 Edge Cases

| ID | Caso | Expectativa |
|----|------|-------------|
| EDGE-001 | Foto borrada | Extração funciona, tempo OK |
| EDGE-002 | Múltiplas cores na região | Cor dominante extraída |
| EDGE-003 | Zoom máximo (5x) | Tempo não aumenta |
| EDGE-004 | Cold start | Primeira extração pode ser mais lenta |

---

## 7. Expected Results

### 7.1 Performance Targets

| Cenário | Target | Tolerance |
|---------|--------|-----------|
| Extração simples | < 1500ms | +1500ms (max 3000ms) |
| Com compensação | < 1700ms | +1300ms (max 3000ms) |
| Consecutivas (5x) | < 1500ms cada | Nenhuma degradação |
| Acromáticas | < 1500ms | +1500ms (max 3000ms) |

### 7.2 Architecture Analysis Estimate

Baseado na análise do código:

| Operação | Complexidade | Tempo Estimado (SD665) |
|----------|--------------|------------------------|
| `instantiateImageCodec()` | O(pixels) | ~500-1000ms |
| `toByteData()` | O(pixels) | ~200-500ms |
| `_extractRegionPixels()` | O(6400) | ~5-10ms |
| `_calculateAverageHSV()` | O(6400) | ~10-20ms |
| Compensação + Conversão | O(1) | <1ms |
| **Total Estimado** | - | **700-1500ms** |

---

## 8. Reporting Template

### 8.1 Test Execution Report

```markdown
# Test Execution Report - US-002 Performance

**Date:** YYYY-MM-DD
**Tester:** [Name]
**Device:** [Model] / [OS Version]
**Build:** Debug / Version X.X.X

## Results Summary

| Test Case | Result | Time (ms) | Notes |
|-----------|--------|-----------|-------|
| TC-PERF-001 | PASS/FAIL | XXX | |
| TC-PERF-002 | PASS/FAIL | XXX avg | |
| TC-PERF-003 | PASS/FAIL | XXX | |
| TC-PERF-004 | PASS/FAIL | XXX | |

## Detailed Results

### TC-PERF-001: Extração Simples
- Run 1: XXXms
- Run 2: XXXms
- Run 3: XXXms
- **Average:** XXXms
- **Status:** PASS/FAIL

[Screenshot of log]

### TC-PERF-002: Extrações Consecutivas
| Extração | Tempo (ms) |
|----------|------------|
| 1ª cor | XXX |
| 2ª cor | XXX |
| 3ª cor | XXX |
| 4ª cor | XXX |
| 5ª cor | XXX |

Tendência: [Estável/Crescente/Decrescente]

### TC-PERF-003: Condições de Luz
- Luz natural (baseline): XXXms
- Sombra (V<40%): XXXms (+YYms)
- Superexposição: XXXms (+ZZms)

### TC-PERF-004: Cores Acromáticas
- Preto: XXXms
- Branco: XXXms
- Cinza: XXXms

## Conclusion

**Overall Status:** PASS / FAIL

**Issues Found:**
- [None / List issues]

**Recommendations:**
- [None / List recommendations]
```

---

## 9. Exit Criteria

### 9.1 Test Completion Criteria

- [ ] Todos os 4 cenários executados
- [ ] Mínimo 3 runs por cenário
- [ ] Resultados documentados com screenshots
- [ ] Report preenchido e revisado

### 9.2 Pass Criteria

| Critério | Threshold |
|----------|-----------|
| TC-PERF-001 | 100% das runs < 3000ms |
| TC-PERF-002 | 100% das 5 extrações < 3000ms |
| TC-PERF-003 | Compensação adiciona < 200ms |
| TC-PERF-004 | 100% das runs < 3000ms |

### 9.3 Fail Criteria

Qualquer um dos seguintes:
- Mais de 1 run com tempo >= 3000ms
- Degradação progressiva em extrações consecutivas (> 20% de aumento)
- Crash ou erro durante extração

---

## 10. Risks & Mitigations

| Risk | Probability | Impact | Mitigation |
|------|-------------|--------|------------|
| Device indisponível | Medium | High | Usar dispositivo alternativo |
| Variabilidade de rede | N/A | N/A | Processamento é local |
| Variabilidade de hardware | Low | Medium | Executar múltiplas runs |
| Thermal throttling | Medium | Medium | Testar com device em temperatura ambiente |

---

## 11. References

- **Story:** [US-002-criar-perfil.md](../planning/stories/US-002-criar-perfil.md)
- **ADR:** [ADR-004-profile-creation-architecture.md](../decisions/ADR-004-profile-creation-architecture.md)
- **Design:** [design-us002-profile-creation.md](../architecture/design-us002-profile-creation.md)
- **Code:** `color_extraction_service.dart:71-173`

---

## 12. Approval

| Role | Name | Date | Signature |
|------|------|------|-----------|
| QA Lead | Guardian Agent | 2026-02-02 | ✅ |
| Tech Lead | - | - | Pending |
| Product Owner | - | - | Pending |

---

*Document created by Guardian Agent*
*Ready for manual QA execution*
