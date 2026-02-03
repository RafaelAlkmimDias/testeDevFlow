# ADR-004: Arquitetura de Criação de Perfil de Cores

**Status:** Accepted
**Decision Date:** 2026-01-31
**Decided by:** Architect Agent
**Technical Story:** US-002 - Criar Perfil de Cores via Foto

---

## Context

A US-002 define o fluxo de criação de perfil de cores, que é a feature core do Arrow Finder MVP. O usuário precisa:

1. Receber orientações sobre como tirar boas fotos
2. Capturar foto da pena da flecha
3. Selecionar região com a cor desejada (zoom/pan)
4. Extrair e validar a cor
5. Repetir para múltiplas cores (até 5)
6. Nomear e salvar o perfil

Este ADR documenta as decisões arquiteturais tomadas para implementar este fluxo.

---

## Decisions

### D1: Arquitetura de Navegação do Fluxo

**Decisão:** Usar StatefulWidget com enum de steps em vez de Navigator aninhado ou PageView.

**Rationale:**

| Opção | Prós | Contras |
|-------|------|---------|
| **StatefulWidget + enum** | Simples, controle total, fácil de debugar | Estado local, não persiste em hot reload |
| Navigator 2.0 aninhado | Navegação declarativa, deep linking | Complexidade alta, overkill para fluxo linear |
| PageView | Swipe entre páginas | Não permite navegação não-linear (ex: voltar da captura para tips) |
| GoRouter sub-routes | Rotas tipadas, deep linking | Setup overhead, não necessário para fluxo modal |

**Consequências:**
- (+) Código simples e legível
- (+) Fácil de entender o estado atual
- (+) Sem dependências extras
- (-) Estado perdido se tela for destruída (aceitável - usuário recomeça)
- (-) Não suporta deep linking (não necessário para este fluxo)

### D2: Padrão de Captura de Foto

**Decisão:** Usar package `camera` oficial com configuração fixa (flash OFF, resolução high).

**Rationale:**

| Aspecto | Decisão | Justificativa |
|---------|---------|---------------|
| **Flash** | Sempre OFF | Reflexos distorcem cores |
| **Resolução** | `ResolutionPreset.high` (1080p) | Equilíbrio entre qualidade e performance |
| **Formato** | JPEG | Padrão, boa compressão |
| **Câmera** | Traseira (fallback: frontal) | Melhor qualidade para objetos |

**Consequências:**
- (+) Configuração consistente em todos os devices
- (+) Evita problemas de extração causados por flash
- (-) Usuário não pode ligar flash (aceitável - dica de luz natural)

### D3: Região de Seleção Fixa vs Redimensionável

**Decisão:** Região FIXA de 80x80dp com zoom/pan na foto.

**Rationale:**

| Opção | UX | Complexidade | Precisão |
|-------|-----|--------------|----------|
| **Região fixa + zoom/pan** | Intuitiva (como Instagram crop) | Média | Alta |
| Região redimensionável | Confusa para leigos | Alta | Média |
| Tap para selecionar | Simples | Baixa | Baixa |

O padrão "região fixa + manipular imagem" é familiar para usuários de apps de edição de foto.

**Consequências:**
- (+) UX familiar (Instagram, fotos de perfil)
- (+) Precisão alta (zoom permite ver detalhes)
- (+) Não precisa explicar como redimensionar
- (-) Requer implementação de gestos (pinch/pan)

### D4: Processamento de Cor (Flutter vs Nativo)

**Decisão:** Usar Dart/Flutter para extração de cor de foto estática.

**Rationale:**

| Contexto | Decisão | Justificativa |
|----------|---------|---------------|
| **Detecção em tempo real** (US-003) | Nativo (Kotlin/Swift) | Performance crítica (>15 FPS) |
| **Extração de cor de foto** (US-002) | Flutter/Dart | Performance OK (<3s), simplicidade |

Para extração de cor de uma região 80x80dp de uma foto estática, Dart é suficiente:
- Não há requisito de tempo real
- Operação única (não contínua)
- Código único (não duplicar para Android/iOS)

**Consequências:**
- (+) Código único (Flutter)
- (+) Mais fácil de manter
- (+) Mais fácil de testar
- (-) Se performance for problema, pode migrar para nativo (improvável)

### D5: Compensação de Iluminação

**Decisão:** Implementar compensação simples baseada em Value (V) e Saturation (S).

**Algoritmo:**

```dart
HSVColor compensate(HSVColor original) {
  var h = original.hue;
  var s = original.saturation;
  var v = original.value;

  // Sombra: aumentar brilho
  if (v < 0.40) {
    v = min(1.0, v + 0.20);
  }

  // Superexposição: aumentar saturação
  if (v > 0.90 && s < 0.20) {
    s = min(1.0, s + 0.15);
  }

  return HSVColor.fromAHSV(1.0, h, s, v);
}
```

**Rationale:**
- Hue (H) deve ser preservado - é a "cor real"
- Value (V) muito baixo indica sombra - compensar aumentando brilho
- Saturation (S) muito baixa com V alto indica superexposição - compensar saturação

**Consequências:**
- (+) Melhora detecção em condições de luz variáveis
- (+) Algoritmo simples e determinístico
- (-) Não resolve casos extremos (foto completamente preta/branca)
- (-) Pode "inventar" saturação que não existe (mitigado pelo aviso)

### D6: Persistência de Perfis

**Decisão:** Usar SharedPreferences para MVP, com possibilidade de migrar para Hive/SQLite.

**Rationale:**

| Storage | Prós | Contras | Quando usar |
|---------|------|---------|-------------|
| **SharedPreferences** | Simples, já no projeto | Não otimizado para queries | MVP, poucos perfis (<20) |
| Hive | Rápido, NoSQL, typed | Dependência extra, migration | Se precisar de queries |
| SQLite/Drift | SQL completo, queries complexas | Overhead de setup | Se tiver relacionamentos |

Para MVP com ~5-10 perfis, SharedPreferences é suficiente.

**Consequências:**
- (+) Zero setup adicional
- (+) Funciona offline
- (+) Simples de implementar
- (-) Serialização manual (JSON)
- (-) Não escala para 100+ perfis (ok para MVP)

### D8: InteractiveViewer para Zoom/Pan (NOVO)

**Decisão:** Usar o widget nativo `InteractiveViewer` do Flutter para zoom/pan da foto.

**Rationale:**

| Opção | Prós | Contras |
|-------|------|---------|
| **InteractiveViewer (Flutter)** | Nativo, gestos otimizados, API simples | Limitações em customização avançada |
| photo_view package | Feature-rich, hero animations | Dependência extra, overhead |
| GestureDetector custom | Controle total | Complexidade alta, bugs de gestos |

O InteractiveViewer atende todos os requisitos:
- Pinch to zoom (1x - 5x)
- Pan para mover
- API de transformação para calcular coordenadas

**Consequências:**
- (+) Zero dependências extras
- (+) Performance otimizada
- (+) Gestos familiares aos usuários
- (-) TransformationController requer cálculos manuais para coordenadas

### D9: Extração de Cor em Dart (NOVO)

**Decisão:** Usar o package `image` do Dart para extração de cor de foto estática.

**Rationale:**

| Contexto | Abordagem | Justificativa |
|----------|-----------|---------------|
| Foto estática | Dart + `image` package | Performance aceitável, código único |
| Tempo real | Nativo (já existe) | Performance crítica |

Para extração de cor de uma região 80x80dp:
- Decodificar JPEG uma vez
- Iterar sobre ~6400 pixels
- Calcular média HSV

Benchmark estimado: < 500ms em dispositivos médios.

**Consequências:**
- (+) Código único (Dart) para iOS/Android
- (+) Fácil de testar e manter
- (+) Package `image` já é dependência comum
- (-) Não reutiliza código nativo existente (aceitável - contextos diferentes)

### D10: Compensação de Iluminação Determinística (NOVO)

**Decisão:** Usar algoritmo simples baseado em thresholds V e S, sem ML.

**Algoritmo:**
```
SE V < 40% ENTÃO V += 20% (sombra)
SE V > 90% E S < 20% ENTÃO S += 15% (superexposição)
H permanece inalterado (preservar matiz)
```

**Rationale:**

| Opção | Complexidade | Precisão | Explicabilidade |
|-------|--------------|----------|-----------------|
| **Thresholds fixos** | Baixa | Média | Alta |
| Histograma adaptativo | Média | Alta | Média |
| ML/deep learning | Alta | Muito alta | Baixa |

Para MVP, thresholds fixos são suficientes:
- Previsíveis e testáveis
- Usuário entende o comportamento
- Fácil de ajustar se necessário

**Consequências:**
- (+) Algoritmo determinístico e testável
- (+) Sem overhead de ML
- (+) Usuário pode entender os ajustes
- (-) Não cobre todos os casos edge (ok - aviso para casos extremos)

### D11: Sistema de Avisos Não-Bloqueantes (NOVO)

**Decisão:** Avisos de cores problemáticas são informativos, não bloqueantes.

**Rationale:**

O usuário sabe mais sobre seu caso de uso do que o sistema:
- Pode ter flecha verde e usar em ambiente indoor
- Pode querer cor acromática conscientemente
- Bloquear frustra usuários avançados

**Implementação:**
1. Detectar cor problemática (verde/marrom/acromático)
2. Exibir aviso educado explicando o risco
3. Oferecer "Manter" ou "Escolher outra"
4. **Nunca impedir** a ação do usuário

**Consequências:**
- (+) UX respeitosa (confia no usuário)
- (+) Educa sobre limitações sem impor
- (-) Usuário pode ignorar avisos importantes (aceitável)

### D12: Prioridade de Avisos Múltiplos (NOVO - 2026-01-31)

**Decisão:** Avisos são processados sequencialmente em ordem de prioridade.

**Ordem de Prioridade:**
1. `similarExists` - Prevenção de duplicatas (mais importante)
2. `problematicGreen` - Verde/grama comum em ambientes outdoor
3. `problematicBrown` - Marrom/terra também comum outdoor
4. `achromatic` - Informativo apenas (menor impacto)

**Rationale:**

Múltiplos avisos devem ser mostrados um de cada vez para:
- Evitar sobrecarga cognitiva
- Permitir decisão clara em cada caso
- Se usuário cancelar em qualquer aviso, abortar sequência

**Comportamento:**
```
Se usuário seleciona "Escolher outra" em QUALQUER aviso:
  → Abortar toda a sequência
  → Voltar para seleção de cor

Se usuário seleciona "Manter" ou "Manter ambas":
  → Continuar para próximo aviso (se houver)
  → Após último aviso, adicionar cor ao perfil
```

**Consequências:**
- (+) UX clara e previsível
- (+) Decisões granulares
- (-) Pode ser tedioso se muitos avisos (mitigado: máx 2-3 avisos típicos)

### D13: Boundaries Inclusivos para Ranges HSV (NOVO - 2026-01-31)

**Decisão:** Usar comparação inclusiva (`>=` e `<=`) para ranges de cores.

**Exemplo:**
```dart
// H=60° exatamente DISPARA warning de verde
// H=59° NÃO dispara warning de verde
bool isGreen = color.h >= 60 && color.h <= 150;
```

**Rationale:**

- Comportamento consistente nas bordas
- Mais seguro: incluir borderline é melhor que excluir
- Fácil de entender e testar

### D14: Achromatic com Botão Único (NOVO - 2026-01-31)

**Decisão:** Aviso de cor acromática mostra apenas botão "Entendi" (não "Escolher outra").

**Rationale:**

Cores acromáticas (preto/branco/cinza) são:
- Intencionais na maioria dos casos (flechas pretas são comuns)
- Informativas apenas (não "problemáticas")
- Não devem pressionar usuário a escolher outra

**Consequências:**
- (+) UX menos intrusiva para cores intencionais
- (+) Diferencia aviso informativo de aviso de problema
- (-) Consistência menor entre tipos de aviso (aceitável)

### D15: Extração ColorListPage para Widget Dedicado (NOVO - 2026-01-31)

**Decisão:** Extrair placeholder inline para `ColorListPage` como StatelessWidget.

**Rationale:**

| Opção | Prós | Contras |
|-------|------|---------|
| **StatelessWidget com callbacks** | Testável, reutilizável, limpo | Requer refatoração |
| Manter inline | Nenhum trabalho | Não testável |
| StatefulWidget | Estado local | Desnecessário |

**Consequências:**
- (+) Código modular e testável
- (+) Separação de responsabilidades
- (-) Mais um arquivo (aceitável)

### D16: Swipe-to-Delete com Dismissible (NOVO - 2026-01-31)

**Decisão:** Usar `Dismissible` com `DismissDirection.endToStart` (swipe left).

**Rationale:**

| Opção | UX | Complexidade |
|-------|-----|--------------|
| **Dismissible (Flutter)** | Familiar, animação pronta | Baixa |
| flutter_slidable | Mais opções | Dependência extra |
| Custom GestureDetector | Controle total | Alta |

**Consequências:**
- (+) Padrão de UX reconhecido
- (+) Zero dependências extras
- (-) Menos opções de customização (não necessário)

### D17: Confirmação via confirmDismiss (NOVO - 2026-01-31)

**Decisão:** Usar `confirmDismiss` do Dismissible para exibir dialog de confirmação.

**Comportamento:**
1. Usuário faz swipe left
2. Dialog aparece: "Remover esta cor?"
3. Confirma → cor removida com animação
4. Cancela → cor volta para posição original

**Consequências:**
- (+) UX fluida e previsível
- (+) Previne remoção acidental
- (+) Funciona com tap no ícone também

### D18: Feedback de Limite com SnackBar (NOVO - 2026-01-31)

**Decisão:** Mostrar SnackBar "Limite de 5 cores atingido" antes da transição automática.

**Rationale:**

| Opção | UX | Intrusividade |
|-------|-----|---------------|
| **SnackBar + transição** | Feedback sutil + fluxo contínuo | Baixa |
| Modal bloqueante | Força leitura | Alta |
| Transição instantânea | Pode confundir | Nenhuma |

**Consequências:**
- (+) Usuário entende porque está mudando de tela
- (+) Não interrompe fluxo
- (-) Delay de 800ms (aceitável para feedback)

### D19: Validação de Nome de Perfil (NOVO - 2026-02-01)

**Decisão:** Implementar validação restritiva para nome de perfil.

**Regras definidas pelo stakeholder:**

| Regra | Decisão |
|-------|---------|
| Emoji | **NÃO permitir** |
| Caracteres especiais | Apenas **# e -** permitidos (além de alfanuméricos) |
| Acentos | **Permitir** (essencial para português) |
| Caracteres invisíveis | **Remover silenciosamente** |
| Validação | **Tempo real + submit** |
| Contagem | **String.length** (sem emoji, não precisa graphemes) |

**Caracteres permitidos:**
```
a-z A-Z 0-9         (alfanuméricos)
À-ÿ                 (acentos Latin-1)
' '                 (espaço, normalizado)
'-'                 (hífen)
'#'                 (hashtag)
```

**Caracteres rejeitados:**
```
🏹🎯❤️              (emoji)
@ ! $ % & * ( ) etc (especiais)
\u200B \uFEFF etc   (invisíveis)
```

**Regex de validação:**
```dart
static final _allowedPattern = RegExp(r'^[a-zA-ZÀ-ÿ0-9\s\-#]+$');
```

**Sanitização automática:**
1. Remover caracteres invisíveis
2. Trim início/fim
3. Normalizar espaços múltiplos para único

**Consequências:**
- (+) Validação simples e previsível
- (+) Evita problemas de contagem com emoji
- (+) Suporta português brasileiro (acentos)
- (-) Usuário não pode usar emoji em nomes (decisão do stakeholder)

### D20: Tratamento de Erro de Persistência (NOVO - 2026-02-01)

**Decisão:** Exibir SnackBar de erro e manter usuário na tela de nome.

**Rationale:**

| Opção | Prós | Contras |
|-------|------|---------|
| **SnackBar não-bloqueante** | Permite retry imediato, não perde dados | Menos intrusivo |
| Dialog bloqueante | Força leitura | Interrompe fluxo |
| Retry automático | Transparente | Pode frustrar se persistir |

**Consequências:**
- (+) Usuário não perde dados digitados
- (+) Pode tentar novamente imediatamente
- (-) Mensagem pode ser ignorada (aceitável - botão continua habilitado)

### D21: Feedback de Loading no Botão (NOVO - 2026-02-01)

**Decisão:** Mostrar CircularProgressIndicator dentro do botão durante salvamento.

**Rationale:**
- Padrão comum em apps móveis
- Feedback visual claro e localizado
- Não bloqueia tela inteira

**Consequências:**
- (+) UX familiar
- (+) Indica claramente que algo está acontecendo
- (-) Requer gestão de estado `isSaving`

### D22: Prevenção de Double-Tap (NOVO - 2026-02-01)

**Decisão:** Desabilitar botão após primeiro tap, re-habilitar após conclusão/erro.

**Rationale:**
- Previne múltiplos salvamentos
- UX padrão de forms
- Flag `_isSaving` controla estado

**Consequências:**
- (+) Impossível criar perfis duplicados por acidente
- (+) Comportamento previsível
- (-) Requer lógica de re-habilitação em caso de erro

### D23: Navegação Pós-Salvamento (NOVO - 2026-02-01)

**Decisão:** Usar `Navigator.pop(profile)` para retornar perfil criado à tela anterior.

**Rationale:**

| Opção | Prós | Contras |
|-------|------|---------|
| **pop(profile)** | Permite highlight na lista | Requer handling do resultado |
| popUntil(home) | Limpa stack | Não passa dados |
| pushReplacement | Simples | Perde stack de navegação |

**Consequências:**
- (+) HomeScreen pode fazer highlight do perfil recém-criado
- (+) Stack de navegação consistente
- (-) Requer `await Navigator.push()` na tela chamadora

### D24: Geração de ID do Perfil (NOVO - 2026-02-01)

**Decisão:** Usar UUID v4 para gerar IDs únicos de perfis.

**Rationale:**

| Opção | Unicidade | Dependência de Clock | Colisão |
|-------|-----------|---------------------|---------|
| **UUID v4** | Alta | Não | Negligível |
| Timestamp ms | Média | Sim | Possível se clock errado |
| Incremental | Baixa | Não | Possível entre reinstalls |

**Consequências:**
- (+) Unicidade garantida
- (+) Não depende de clock do device
- (-) Requer package `uuid`

### D25: Default Profile Automático (NOVO - 2026-02-01)

**Decisão:** Primeiro perfil criado é marcado como default automaticamente.

**Rationale:**
- UX do onboarding: perfil funcional imediatamente
- Usuário pode mudar default depois
- Evita estado "nenhum perfil selecionado"

**Consequências:**
- (+) Detecção funciona logo após criar primeiro perfil
- (+) Não requer escolha explícita do usuário
- (-) Usuário pode não perceber conceito de "default" inicialmente (aceitável)

### D26: Highlight Animation para Novo Perfil (NOVO - 2026-02-01)

**Decisão:** Perfil recém-criado tem destaque visual por 2 segundos na lista.

**Implementação:**
- Background: `primaryContainer`
- Animation: Pulse scale (1.0 → 1.02) com `repeat(reverse: true)`
- Duration: 2 segundos, depois para

**Consequências:**
- (+) Feedback visual claro de sucesso
- (+) Usuário identifica onde está o novo perfil
- (-) Requer AnimationController (complexidade aceitável)

### D27: ProfileRepository Interface (NOVO - 2026-02-01)

**Decisão:** Criar interface abstrata para permitir troca de implementação.

**Rationale:**
- Padrão Repository já usado em OnboardingRepository
- Permite migrar de SharedPreferences para Hive/SQLite sem refatorar
- Facilita testes com mocks

**Interface definida:**
```dart
abstract class ProfileRepository {
  Future<List<ColorProfile>> getAllProfiles();
  Future<ColorProfile?> getProfileById(String id);
  Future<ColorProfile?> getDefaultProfile();
  Future<void> saveProfile(ColorProfile profile);
  Future<void> deleteProfile(String id);
  Future<void> setDefaultProfile(String id);
  Future<bool> isFirstProfile();
  Future<int> getProfileCount();
}
```

**Consequências:**
- (+) Testabilidade via mocks
- (+) Flexibilidade de implementação
- (-) Mais código inicial (interface + impl)

---

### D28: Instrumentação de Performance (NOVO - 2026-02-02)

**Decisão:** Adicionar `Stopwatch` para medir tempo de processamento de imagem com logs condicionais.

**Rationale:**

O requisito de performance da US-002 especifica:
- Target: < 3 segundos
- Escopo: Apenas processamento de imagem (não inclui UI)
- Device: Xiaomi Redmi Note 8 (SD665) / iPhone XR

Sem instrumentação, validação é subjetiva (cronômetro manual). Com `Stopwatch`:
- Medição objetiva e precisa
- Logs facilitam QA manual
- Zero overhead em release (condicional `kDebugMode`)

**Implementação:**

```dart
// ColorExtractionService.extractFromBytes()
Future<ExtractionResult> extractFromBytes({...}) async {
  final stopwatch = kDebugMode ? (Stopwatch()..start()) : null;

  try {
    // [1] Decodificar imagem
    final codec = await ui.instantiateImageCodec(imageBytes);
    // [2] Converter para ByteData
    final byteData = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    // [3-6] Extração, cálculo HSV, compensação...

    if (kDebugMode && stopwatch != null) {
      stopwatch.stop();
      debugPrint('🎨 Image processing: ${stopwatch.elapsedMilliseconds}ms');
    }

    return ExtractionResult.success(color: extractedColor);
  } catch (e) {
    // Error handling...
  }
}
```

**Saída de Log Esperada:**
```
🎨 Image processing: 847ms
```

**Consequências:**
- (+) Validação objetiva possível via logs
- (+) Zero overhead em release builds (`kDebugMode` é false)
- (+) Facilita QA manual com dados precisos
- (+) Permite benchmarking em diferentes devices
- (-) Requer rebuild do app para ativar (aceitável)
- (-) Log pode poluir console em debug (mitigado: apenas 1 linha por extração)

**Condições de Teste Definidas:**
| Parâmetro | Valor |
|-----------|-------|
| Resolução | Full HD (1920x1080) |
| Memória | Não considerada |
| Throttling | Não considerado |
| Device Android | Xiaomi Redmi Note 8 (SD665, 4GB) |
| Device iOS | iPhone XR (A12, 3GB) |
| Target | < 3000ms |

**Validação QA:**
```
1. Build app em modo debug
2. Capturar foto Full HD
3. Extrair cor de região
4. Verificar log: "🎨 Image processing: XXXms"
5. PASS se XXX < 3000
```

---

### D7: Tratamento de Cores Acromáticas

**Decisão:** Flag `isAchromatic` com comparação baseada em Value (V) em vez de Hue (H).

**Rationale:**

Para preto, branco e cinza, o Hue (H) é irrelevante ou inconsistente. A detecção deve usar:

```
Se isAchromatic:
  Comparar: ΔV < threshold
Senão:
  Comparar: ΔH, ΔS, ΔV
```

**Consequências:**
- (+) Detecção funciona para flechas preto/branco
- (+) Lógica clara e documentada
- (-) Complexidade adicional no algoritmo de comparação
- (-) Usuário precisa ser avisado sobre limitações

---

## Alternatives Considered

### A1: React Native / Expo

Considerado usar Expo Camera para simplificar.

**Por que rejeitado:**
- Projeto já está em Flutter
- Reescrita total desnecessária
- Flutter camera package é maduro

### A2: ML Kit para extração de cor

Considerado usar ML Kit Color Extraction.

**Por que rejeitado:**
- Overkill para região pequena (80x80dp)
- Latência adicional de rede (alguns serviços)
- Algoritmo simples resolve o problema

### A3: Picker de cor padrão (color_picker package)

Considerado usar package de color picker existente.

**Por que rejeitado:**
- UX não é intuitiva para leigos
- Usuário quer extrair da foto, não escolher manualmente
- Ajuste manual é para casos edge, não fluxo principal

---

## Implementation Plan

### Phase 1: AC1 + AC2 ✅ COMPLETED (2026-01-31)
- [x] Design técnico (este documento + design-us002)
- [x] Implementar `PreCaptureTipsPage` ✅
- [x] Implementar `CapturePhotoPage` com câmera configurada ✅
- [x] Implementar `CreateProfileScreen` (orquestrador básico) ✅
- [x] Testes de widget (12 testes passando) ✅
- [x] QA Review aprovado pelo Guardian Agent ✅

### Phase 2: AC3-AC6 ✅ COMPLETED (2026-01-31)
**Arquivos criados:**
- `lib/features/profile/domain/models/profile_color.dart` - Modelos ProfileColor, ColorProfile e HSVValue
- `lib/features/profile/domain/services/color_extraction_service.dart` - Serviço de extração com compensação
- `lib/features/profile/presentation/create_profile/select_color_page.dart` - Tela zoom/pan com InteractiveViewer
- `test/profile/profile_color_test.dart` - Testes unitários (47 testes)
- `test/profile/color_extraction_service_test.dart` - Testes de extração (18 testes)
- `test/profile/select_color_page_test.dart` - Testes de widget (11 testes)

**Tasks:**
- [x] Implementar modelos ProfileColor e ColorProfile
- [x] Implementar ColorExtractionService com compensação de iluminação
- [x] Implementar SelectColorPage com InteractiveViewer
- [x] Implementar preview de cor em tempo real
- [x] Integrar no CreateProfileScreen
- [x] Testes unitários e de widget (68 testes passando)

### Phase 3: AC7-AC11 (DEPENDS ON PHASE 2)

**AC7-AC9 (Avisos) - COMPLETED ✅**

**Arquivos criados:**
- `lib/features/profile/domain/services/color_warning_service.dart` - Serviço de avisos ✅
- `lib/features/profile/presentation/widgets/color_warning_dialog.dart` - Diálogos ✅
- `test/profile/color_warning_service_test.dart` - 46 testes ✅
- `test/profile/color_warning_dialog_test.dart` - 24 testes ✅

**Tasks AC7-AC9:**
- [x] Implementar ColorWarningService (ranges HSV, detecção) ✅
- [x] Implementar ColorWarningDialog (avisos educados) ✅
- [x] Testes de widget para diálogos ✅

---

**AC10-AC11 (Loop de Cores) - COMPLETED ✅**

**Arquivos criados:**
- `lib/features/profile/presentation/create_profile/color_list_page.dart` - Widget extraído ✅
- `test/profile/color_list_page_test.dart` - 16 testes de widget ✅

**Arquivos modificados:**
- `create_profile_screen.dart` - Integração com ColorListPage ✅
- `create_profile_screen.dart` - Feedback SnackBar ao atingir 5 cores ✅

**Tasks AC10-AC11:**
- [x] Extrair ColorListPage como StatelessWidget (D15) ✅
- [x] Implementar ColorCard com Dismissible (D16) ✅
- [x] Implementar confirmDismiss para confirmação (D17) ✅
- [x] Adicionar feedback SnackBar ao atingir 5 cores (D18) ✅
- [x] Integrar ColorListPage no CreateProfileScreen ✅
- [x] Testes de widget (16 testes) ✅

### Phase 4: AC12-AC13 (Name Validation) ✅ COMPLETED (2026-02-01)
**Arquivos criados:**
- `lib/features/profile/domain/services/profile_name_validator.dart` - Validador de nome (D19) ✅
- `lib/features/profile/presentation/create_profile/name_profile_page.dart` - Nomear perfil ✅
- `test/profile/profile_name_validator_test.dart` - 72 testes unitários ✅
- `test/profile/name_profile_page_test.dart` - 24 testes de widget ✅

**Tasks:**
- [x] Implementar ProfileNameValidator (D19) ✅
- [x] Implementar NameProfilePage com validação inline em tempo real ✅
- [x] Testes unitários e de widget (96 testes passando) ✅
- [x] QA Review aprovado pelo Guardian Agent ✅

### Phase 5: AC14-AC15 (Persistence & Save) ✅ COMPLETED (2026-02-01)

**Status:** Implemented and QA Approved
**Related Decisions:** D20-D27

**Arquivos criados:**
- `lib/features/profile/data/profile_repository.dart` - Interface abstrata ✅
- `lib/features/profile/data/profile_repository_impl.dart` - Implementação SharedPreferences ✅
- `lib/features/profile/presentation/home/home_screen.dart` - Tela principal com lista ✅
- `lib/features/profile/presentation/widgets/profile_card.dart` - Card com highlight ✅
- `test/profile/profile_repository_test.dart` - 22 testes unitários ✅

**Arquivos modificados:**
- `lib/features/profile/presentation/create_profile/name_profile_page.dart` - Save logic ✅
- `lib/features/profile/presentation/create_profile/create_profile_screen.dart` - Repository injection ✅
- `lib/core/storage/storage_service.dart` - `StorageKeys.colorProfiles` ✅
- `lib/main.dart` - ProfileRepository initialization ✅
- `pubspec.yaml` - `uuid: ^4.2.2` ✅

**Tasks completadas:**

| # | Task | Complexidade | Status |
|---|------|--------------|--------|
| T1 | Criar interface `ProfileRepository` | 0.5 pt | ✅ |
| T2 | Implementar `ProfileRepositoryImpl` | 1 pt | ✅ |
| T3 | Adicionar package `uuid` | 0.1 pt | ✅ |
| T4 | Atualizar `StorageKeys` com `colorProfiles` | 0.1 pt | ✅ |
| T5 | Modificar `NameProfilePage` com save logic | 1 pt | ✅ |
| T6 | Injetar repository no fluxo (DI) | 0.5 pt | ✅ |
| T7 | Criar `ProfileCard` com highlight | 0.5 pt | ✅ |
| T8 | Atualizar HomeScreen com lista de perfis | 1 pt | ✅ |
| T9 | Testes unitários do repository | 1 pt | ✅ |
| T10 | Testes de widget do save flow | 1 pt | ✅ |

**Testes:** 303/303 passando (profile feature completa)

---

## Follow-up Actions

### Phase 1 ✅ COMPLETED
- [x] Criar design técnico detalhado (docs/architecture/design-us002)
- [x] Documentar decisões (este ADR)
- [x] @builder implementar AC1 (PreCaptureTipsPage) ✅
- [x] @builder implementar AC2 (CapturePhotoPage) ✅
- [x] @guardian QA review (APPROVED 2026-01-31) ✅
- [x] @chronicler documentar no CHANGELOG ✅

### Phase 2 ✅ COMPLETED (2026-01-31)
- [x] @builder implementar ProfileColor e ColorProfile models
- [x] @builder implementar ColorExtractionService
- [x] @builder implementar SelectColorPage com InteractiveViewer
- [x] @guardian QA review Phase 2 ✅ (APPROVED 2026-01-31)

### Phase 3 ✅ COMPLETED (2026-01-31)
- [x] @builder implementar ColorWarningService ✅
- [x] @builder implementar ColorWarningDialog ✅
- [x] @builder implementar ColorListPage ✅
- [x] @guardian QA review Phase 3 ✅

### Phase 4 ✅ COMPLETED (2026-02-01)
- [x] @builder implementar ProfileNameValidator (D19) ✅
- [x] @builder implementar NameProfilePage com validação inline ✅
- [x] @guardian QA review (APPROVED 2026-02-01) ✅
- [x] @chronicler documentar no CHANGELOG ✅

### Phase 5 ✅ COMPLETED (2026-02-01)
- [x] @builder criar ProfileRepository interface (D27) ✅
- [x] @builder implementar ProfileRepositoryImpl com SharedPreferences ✅
- [x] @builder adicionar package uuid (D24) ✅
- [x] @builder modificar NameProfilePage com save logic (D20, D21, D22) ✅
- [x] @builder criar ProfileCard com highlight animation (D26) ✅
- [x] @builder atualizar HomeScreen com lista de perfis (D23, D25) ✅
- [x] @builder injetar repository no fluxo (DI) ✅
- [x] @guardian testes unitários do repository (22 testes) ✅
- [x] @guardian testes de widget do save flow ✅
- [x] @guardian QA review final (APPROVED 2026-02-01) ✅
- [x] @chronicler documentar no CHANGELOG ✅

### Performance Validation ⏳ READY FOR EXECUTION (D28)
- [x] @builder implementar instrumentação com Stopwatch no ColorExtractionService ✅ (2026-02-02)
- [x] @guardian criar QA Test Plan para validação manual ✅ (2026-02-02)
- [ ] @guardian QA manual em Xiaomi Redmi Note 8 / iPhone XR
- [ ] Validar log: "🎨 Image processing: XXXms" < 3000ms

**QA Test Plan:** [QA-TEST-PLAN-US002-Performance.md](../quality/QA-TEST-PLAN-US002-Performance.md)

---

## Related ADRs

- **ADR-001**: Abordagem de Processamento de Imagem (relacionado - decisão D4 usa Dart em vez de nativo)
- **ADR-002**: Arquitetura de Detecção em Tempo Real (diferente contexto - tempo real vs foto estática)
- **ADR-003**: Onboarding State Persistence (padrão similar de persistência)

## Related Stories

- **US-002**: Criar Perfil de Cores via Foto (v2.0)
- **US-003**: Detecção em Tempo Real (usa perfis criados aqui)
- **US-005**: Gerenciar Perfis (CRUD de perfis)

---

## References

- [Flutter Camera Package](https://pub.dev/packages/camera)
- [HSV Color Model](https://en.wikipedia.org/wiki/HSL_and_HSV)
- [Image Package (Dart)](https://pub.dev/packages/image)

---

*ADR criado pelo Architect Agent*
*Phase 5 design adicionado em 2026-02-01*
*Phase 5 implementation completed em 2026-02-01*
*D28 (Instrumentação de Performance) adicionado em 2026-02-02*
*D28 implementado em 2026-02-02 - ColorExtractionService.extractFromBytes() agora loga tempo de processamento*
*QA Test Plan criado em 2026-02-02 - Ready for manual execution*
*US-002 COMPLETED - 28 decisions (D1-D28), D28 implemented, QA Test Plan ready*
