# PRD: Arrow Finder - MVP (v1.0)

**Produto:** Arrow Finder
**Versão:** 1.0 (MVP)
**Data:** 2026-01-15
**Status:** In Progress
**Progress:** 2.5/6 stories (64% by points) - US-003 Android implementado e QA Approved, iOS pendente
**Autor:** Strategist Agent

---

## 1. Visão Geral

### 1.1 Problema

Praticantes de arqueria frequentemente perdem flechas que não acertam o alvo. As flechas caem em campos gramados e, devido ao seu formato fino e alongado, penetram na vegetação tornando-se praticamente invisíveis.

**Impactos:**
- **Financeiro:** Flechas custam R$30-150+ cada. Perder 2-3 por sessão = R$100-400/mês
- **Tempo:** 10-30 minutos por sessão gastos procurando em vez de praticando
- **Experiência:** Frustração que pode afastar iniciantes do esporte

### 1.2 Solução Proposta

Aplicativo mobile que utiliza a câmera do celular para detectar flechas em tempo real através das cores das penas (vanes) e nocks. O usuário configura as cores das suas flechas tirando uma foto, e o app destaca visualmente regiões do campo que correspondem a essas cores enquanto ele caminha filmando.

### 1.3 Objetivos do MVP

| Objetivo | Métrica de Sucesso | Meta |
|----------|-------------------|------|
| Validar proposta de valor | Usuários ativos após 30 dias | > 40% retenção |
| Funcionar em tempo real | FPS durante detecção | > 15 FPS |
| Ajudar a encontrar flechas | Taxa de sucesso reportada | > 70% (cores vibrantes) |
| Monetização inicial | Revenue de ads | Cobrir custos de infra |

### 1.4 Público-Alvo

| Persona | Descrição | Necessidade Principal |
|---------|-----------|----------------------|
| **Iniciante** | Novo no esporte, erra muito | Não perder dinheiro com flechas |
| **Praticante Regular** | Treina 2-3x/semana | Otimizar tempo de treino |
| **Competidor** | Flechas caras (R$100+) | Proteger investimento |
| **Clube/Escola** | Gerencia equipamentos | Reduzir prejuízo com perdas |

---

## 2. User Personas Detalhadas

### Persona 1: Carlos - O Iniciante

- **Idade:** 28 anos
- **Experiência:** 3 meses de arqueria
- **Frequência:** 1x por semana
- **Equipamento:** Arco básico, flechas de R$30-50
- **Dor:** Erra muito, já perdeu 8 flechas em 2 meses (R$320)
- **Comportamento:** Usa smartphone Android intermediário
- **Quote:** "Tô quase desistindo, muito caro ficar perdendo flecha"

### Persona 2: Marina - A Competidora

- **Idade:** 35 anos
- **Experiência:** 5 anos, compete regionalmente
- **Frequência:** 4x por semana
- **Equipamento:** Arco profissional, flechas de R$120-150
- **Dor:** Perder uma flecha = perder set completo (12 flechas iguais)
- **Comportamento:** iPhone atual, exigente com apps
- **Quote:** "Minhas flechas são carbono puro, não posso perder nenhuma"

### Persona 3: Roberto - O Instrutor

- **Idade:** 45 anos
- **Experiência:** 15 anos, dono de escola
- **Frequência:** Diária
- **Equipamento:** Flechas da escola (50+ unidades)
- **Dor:** Alunos perdem flechas constantemente, prejuízo mensal
- **Comportamento:** Tablet para demonstrações
- **Quote:** "Perco umas 10 flechas por mês só com alunos iniciantes"

---

## 3. Escopo do MVP

### 3.1 In Scope (Fazer)

| Feature | Descrição | Prioridade |
|---------|-----------|------------|
| Cadastro de perfil de cores | Tirar foto das flechas para extrair cores | Must Have |
| Detecção em tempo real | Processar vídeo da câmera destacando cores | Must Have |
| Overlay visual | Mostrar regiões detectadas na tela | Must Have |
| Múltiplos perfis | Suportar diferentes conjuntos de flechas | Should Have |
| Ajuste de sensibilidade | Slider para refinar detecção | Should Have |
| Ads não intrusivos | Banner na tela inicial | Must Have |

### 3.2 Out of Scope (Não Fazer no MVP)

| Feature | Motivo | Versão Planejada |
|---------|--------|------------------|
| Detecção por ML/formato | Complexidade técnica alta | v2.0 |
| Modo offline completo | Requer otimizações | v1.5 |
| Gamificação | Nice-to-have, não essencial | v2.0 |
| Social/compartilhamento | Foco em funcionalidade core | v2.0 |
| Apple Watch/Wearables | Escopo expandido | v3.0 |

### 3.3 Limitações Conhecidas

| Limitação | Impacto | Comunicação ao Usuário |
|-----------|---------|------------------------|
| Vanes verdes | Baixa detecção em grama | Aviso no onboarding + sugestão de cores |
| Luz baixa | Performance reduzida | Indicador de condições na tela |
| Cores neutras (preto, branco) | Detecção imprecisa | Aviso no cadastro do perfil |

---

## 4. Requisitos Funcionais

### RF01 - Onboarding e Cadastro de Perfil de Cores

**Descrição:** Permitir que o usuário cadastre as cores das suas flechas tirando uma foto.

**Fluxo:**
1. Usuário abre o app pela primeira vez
2. Tela de boas-vindas explica o funcionamento
3. Usuário posiciona flechas (mostrando vanes/nocks) e tira foto
4. App processa imagem e extrai cores dominantes
5. Usuário confirma/ajusta cores detectadas
6. Perfil é salvo com nome (ex: "Minhas Easton Vermelhas")

**Critérios de Aceite:**
- [ ] Captura foto com resolução mínima de 1080p
- [ ] Extrai pelo menos 3 cores dominantes da região selecionada
- [ ] Permite ajuste manual das cores (color picker)
- [ ] Salva perfil localmente no dispositivo
- [ ] Permite criar múltiplos perfis (mínimo 5)

### RF02 - Detecção em Tempo Real

**Descrição:** Processar feed da câmera e destacar regiões com cores compatíveis.

**Fluxo:**
1. Usuário seleciona perfil de cores
2. Abre modo de busca (câmera)
3. Aponta câmera para o campo e caminha
4. App processa cada frame em tempo real
5. Regiões com cores compatíveis são destacadas

**Critérios de Aceite:**
- [ ] Processa vídeo a mínimo 15 FPS em dispositivos médios
- [ ] Latência máxima de 200ms entre captura e overlay
- [ ] Funciona em modo paisagem e retrato
- [ ] Não trava ou fecha inesperadamente
- [ ] Consome menos de 500MB de RAM

### RF03 - Overlay Visual

**Descrição:** Mostrar feedback visual claro das regiões detectadas.

**Critérios de Aceite:**
- [ ] Regiões detectadas têm borda colorida pulsante
- [ ] Intensidade do destaque indica confiança da detecção
- [ ] Overlay não obstrui visão do campo
- [ ] Cores do overlay contrastam com o ambiente

### RF04 - Ajuste de Sensibilidade

**Descrição:** Permitir refinamento da detecção durante uso.

**Critérios de Aceite:**
- [ ] Slider de sensibilidade acessível durante busca
- [ ] Mudança aplica imediatamente (sem reiniciar)
- [ ] Configuração persiste entre sessões
- [ ] Valores: Baixa / Média / Alta / Muito Alta

### RF05 - Gerenciamento de Perfis

**Descrição:** CRUD completo de perfis de cores.

**Critérios de Aceite:**
- [ ] Criar novo perfil com foto
- [ ] Editar perfil existente (nome e cores)
- [ ] Deletar perfil com confirmação
- [ ] Listar todos os perfis com preview de cores
- [ ] Definir perfil padrão

### RF06 - Monetização com Ads

**Descrição:** Exibir anúncios não intrusivos.

**Critérios de Aceite:**
- [ ] Banner na tela inicial/lista de perfis
- [ ] Sem ads durante modo de busca ativo
- [ ] Intersticial apenas ao fechar sessão de busca (máx 1x por sessão)
- [ ] Respeitar preferências de privacidade do dispositivo

---

## 5. Requisitos Não-Funcionais

### RNF01 - Performance

| Métrica | Requisito | Método de Validação |
|---------|-----------|---------------------|
| FPS de detecção | >= 15 FPS | Profiling em devices de teste |
| Latência de overlay | <= 200ms | Medição com timestamps |
| Tempo de startup | <= 3 segundos | Cold start measurement |
| Consumo de RAM | <= 500MB | Memory profiler |
| Consumo de bateria | <= 15%/hora de uso | Battery stats |

### RNF02 - Compatibilidade

| Plataforma | Versão Mínima |
|------------|---------------|
| Android | 8.0 (API 26) |
| iOS | 13.0 |

**Dispositivos de Referência (mínimo suportado):**
- Android: Samsung Galaxy A30 ou equivalente
- iOS: iPhone 8

### RNF03 - Usabilidade

- App utilizável com uma mão (durante caminhada)
- Textos legíveis sob luz solar direta
- Feedback tátil (vibração) ao detectar região de alta confiança
- Modo escuro disponível

### RNF04 - Privacidade e Dados

- Todos os dados armazenados apenas localmente
- Nenhuma imagem enviada para servidores
- Sem criação de conta obrigatória
- Ads respeitam LGPD/GDPR

---

## 6. Arquitetura de Alto Nível

```
┌─────────────────────────────────────────────────────────────┐
│                      ARROW FINDER APP                        │
├─────────────────────────────────────────────────────────────┤
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────────────┐  │
│  │     UI      │  │   Estado    │  │    Persistência     │  │
│  │   Flutter   │  │   Riverpod  │  │   SharedPrefs/Hive  │  │
│  └──────┬──────┘  └──────┬──────┘  └──────────┬──────────┘  │
│         │                │                     │             │
│  ┌──────┴────────────────┴─────────────────────┴──────────┐  │
│  │                    Core Services                        │  │
│  ├─────────────────┬─────────────────┬────────────────────┤  │
│  │  Camera Service │  Color Detector │  Profile Manager   │  │
│  │  (camera pkg)   │  (image proc.)  │  (CRUD profiles)   │  │
│  └─────────────────┴─────────────────┴────────────────────┘  │
│                                                              │
│  ┌──────────────────────────────────────────────────────┐   │
│  │                  Platform Channels                    │   │
│  │           (Processamento nativo se necessário)        │   │
│  └──────────────────────────────────────────────────────┘   │
└─────────────────────────────────────────────────────────────┘
```

### Stack Tecnológico Sugerido

| Camada | Tecnologia | Justificativa |
|--------|------------|---------------|
| Framework | Flutter 3.x | Cross-platform, boa performance |
| Estado | Riverpod | Moderno, testável, type-safe |
| Câmera | camera + image | Packages oficiais Flutter |
| Processamento | image, opencv_flutter | Manipulação de pixels |
| Persistência | Hive | Rápido, NoSQL, local |
| Ads | google_mobile_ads | Padrão de mercado |

---

## 7. Wireframes Conceituais

### Tela 1: Home / Lista de Perfis

```
┌────────────────────────────┐
│  🏹 Arrow Finder           │
├────────────────────────────┤
│                            │
│  Meus Perfis de Flechas    │
│                            │
│  ┌──────────────────────┐  │
│  │ 🔴🟡 Easton Carbon   │  │
│  │      ★ Padrão        │  │
│  └──────────────────────┘  │
│                            │
│  ┌──────────────────────┐  │
│  │ 🔵⚪ Flechas Clube   │  │
│  └──────────────────────┘  │
│                            │
│  ┌──────────────────────┐  │
│  │    + Novo Perfil     │  │
│  └──────────────────────┘  │
│                            │
│  ════════════════════════  │
│  [        AD BANNER      ] │
└────────────────────────────┘
```

### Tela 2: Criar Perfil (Captura de Foto)

```
┌────────────────────────────┐
│  ← Novo Perfil             │
├────────────────────────────┤
│                            │
│  Posicione suas flechas    │
│  mostrando as penas/nocks  │
│                            │
│  ┌──────────────────────┐  │
│  │                      │  │
│  │    [CAMERA VIEW]     │  │
│  │                      │  │
│  │   ┌────────────┐     │  │
│  │   │ Área de    │     │  │
│  │   │ detecção   │     │  │
│  │   └────────────┘     │  │
│  │                      │  │
│  └──────────────────────┘  │
│                            │
│     [ 📸 CAPTURAR ]        │
│                            │
│  Dica: Use fundo neutro    │
│  para melhor detecção      │
└────────────────────────────┘
```

### Tela 3: Confirmar Cores

```
┌────────────────────────────┐
│  ← Cores Detectadas        │
├────────────────────────────┤
│                            │
│  Cores encontradas:        │
│                            │
│  🔴 Vermelho    [Editar]   │
│  🟡 Amarelo     [Editar]   │
│  ⬜ Branco      [Remover]  │
│                            │
│      [+ Adicionar cor]     │
│                            │
│  ─────────────────────     │
│                            │
│  Nome do perfil:           │
│  ┌──────────────────────┐  │
│  │ Minhas Easton        │  │
│  └──────────────────────┘  │
│                            │
│     [ ✓ SALVAR PERFIL ]    │
│                            │
│  ⚠️ Aviso: Cores muito     │
│  próximas ao verde podem   │
│  ter detecção reduzida     │
└────────────────────────────┘
```

### Tela 4: Modo Busca (Câmera Ativa)

```
┌────────────────────────────┐
│ Buscando: Easton Carbon    │
├────────────────────────────┤
│                            │
│  ┌──────────────────────┐  │
│  │                      │  │
│  │    [CAMERA FEED]     │  │
│  │                      │  │
│  │      ╔═══════╗       │  │
│  │      ║ MATCH ║       │  │
│  │      ║  87%  ║       │  │
│  │      ╚═══════╝       │  │
│  │                      │  │
│  │                      │  │
│  └──────────────────────┘  │
│                            │
│  Sensibilidade: ████░░ 70% │
│                            │
│  [Pausar]    [✓ Encontrei] │
└────────────────────────────┘
```

---

## 8. User Stories do MVP

As user stories detalhadas estão em arquivos separados:

- `docs/planning/stories/US-001-onboarding.md`
- `docs/planning/stories/US-002-criar-perfil.md`
- `docs/planning/stories/US-003-deteccao-tempo-real.md`
- `docs/planning/stories/US-004-ajuste-sensibilidade.md`
- `docs/planning/stories/US-005-gerenciar-perfis.md`

### Resumo de Stories

| ID | Título | Prioridade | Complexidade | Status |
|----|--------|------------|--------------|--------|
| US-001 | Onboarding do usuário | Must Have | 3 pts | ✅ Completed |
| US-002 | Criar perfil via foto | Must Have | 10 pts | ✅ Completed (14/14 tasks - 100%) |
| US-003 | Detecção em tempo real | Must Have | 15 pts | In Progress (Android: ✅ Code Approved, iOS: Pending, QA: Device tests pending) |
| US-004 | Ajustar sensibilidade | Should Have | 3 pts | Draft |
| US-005 | Gerenciar perfis | Should Have | 5 pts | Draft |
| US-006 | Exibir anúncios | Must Have | 3 pts | Draft |

**Total estimado: 39 pontos** _(atualizado: US-003 13→15 pts para incluir iOS)_
**Concluído: 25 pontos (64%)** _(US-001: 3 pts + US-002: 10 pts + US-003 Android: 12 pts)_

---

## 9. Métricas de Sucesso

### KPIs Primários

| Métrica | Meta MVP | Como Medir |
|---------|----------|------------|
| Downloads | 500 em 3 meses | Store analytics |
| Retenção D30 | > 40% | Firebase Analytics |
| Taxa de sucesso | > 70% (cores vibrantes) | Survey in-app |
| NPS | > 30 | Survey in-app |

### KPIs Secundários

| Métrica | Meta | Como Medir |
|---------|------|------------|
| Sessões/usuário/semana | > 2 | Analytics |
| Tempo médio de busca | < 5 min | Event tracking |
| Perfis criados/usuário | > 1.5 | Analytics |
| Crash rate | < 1% | Crashlytics |

### Critérios de Sucesso do MVP

O MVP será considerado **sucesso** se após 3 meses:
1. ✅ 500+ downloads
2. ✅ 40%+ retenção D30
3. ✅ 70%+ taxa de sucesso reportada
4. ✅ < 1% crash rate

---

## 10. Riscos e Mitigações

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| Performance insuficiente em devices antigos | Média | Alto | Definir device mínimo, otimização agressiva |
| Falsos positivos excessivos | Alta | Médio | Ajuste de sensibilidade, feedback de confiança |
| Detecção ruim em luz baixa | Alta | Médio | Indicador de condições, modo flash |
| Rejeição nas app stores | Baixa | Alto | Seguir guidelines, beta testing |
| Baixa adoção | Média | Alto | Marketing em clubes, parcerias |

---

## 11. Cronograma Sugerido

### Fase 1: Setup e Infraestrutura
- Configurar projeto Flutter
- Setup de CI/CD
- Estrutura de navegação
- Integração com câmera

### Fase 2: Core Features
- Captura e processamento de foto
- Extração de cores
- CRUD de perfis
- Persistência local

### Fase 3: Detecção
- Processamento de vídeo em tempo real
- Algoritmo de detecção por cor
- Overlay visual
- Otimização de performance

### Fase 4: Polish e Monetização
- Integração de ads
- Ajustes de UX
- Testes em dispositivos variados
- Preparação para stores

### Fase 5: Beta e Lançamento
- Beta fechado com clube
- Correções baseadas em feedback
- Lançamento soft (Brasil)
- Monitoramento de métricas

---

## 12. Próximos Passos

1. **Revisão técnica** com @architect para validar arquitetura
2. **Criação de user stories detalhadas**
3. **Design de UI/UX** (ou wireframes mais detalhados)
4. **Início do desenvolvimento** com @builder

---

## Changelog

| Data | Versão | Alteração |
|------|--------|-----------|
| 2026-01-15 | 0.1 | Draft inicial |
| 2026-01-31 | 0.2 | US-001 Onboarding concluída e aprovada pelo QA |
| 2026-01-31 | 0.3 | US-002 refinada (v2.0): complexidade 8→10 pts, região fixa, zoom/pan, compensação de luz |
| 2026-01-31 | 0.3 | US-002 AC1+AC2 implementados e aprovados pelo QA |
| 2026-01-31 | 0.4 | US-002 Phase 2 (AC3-AC6) implementada e aprovada pelo QA (6/14 tasks - 43%) |
| 2026-01-31 | 0.5 | US-002 Phase 3 (AC7-AC9) implementada - Sistema de avisos para cores problemáticas (8/14 tasks - 57%) |
| 2026-01-31 | 0.6 | US-002 Phase 3.5 (AC10-AC11) implementada - Loop de adição de cores (10/14 tasks - 71%) |
| 2026-02-01 | 0.7 | US-002 Phase 4 (AC12-AC13) implementada e aprovada pelo QA - Validação de nome (11/14 tasks - 79%) |
| 2026-02-01 | 0.8 | US-002 Phase 5 (AC14-AC15) implementada e aprovada pelo QA - **US-002 COMPLETED** ✅ (14/14 tasks - 100%) |
| 2026-02-02 | 0.9 | US-002 Performance: D28 instrumentação implementada, QA Test Plan criado, pronto para validação manual |
| 2026-02-02 | 1.0 | US-003 v1.0 Android implementada (12 pts) - SearchScreen, DetectionOverlay, Vibration, Background handling |
| 2026-02-02 | 1.1 | US-003 QA Review: Code Approved ✅ (8.25/10), Security Approved ✅ (9/10), Test Plan created, pending device tests |

---

*Documento gerado pelo Strategist Agent*
