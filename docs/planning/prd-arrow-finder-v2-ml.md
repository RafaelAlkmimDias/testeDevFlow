# PRD: Arrow Finder - v2.0 (Machine Learning)

**Produto:** Arrow Finder
**Versão:** 2.0
**Data:** 2026-01-15
**Status:** Draft (Futuro)
**Autor:** Strategist Agent
**Pré-requisito:** MVP v1.0 validado com sucesso

---

## 1. Contexto

### 1.1 Lições do MVP

Este PRD assume que o MVP (v1.0) foi lançado e validou:
- Demanda real pelo produto
- Modelo de monetização funcional
- Base de usuários ativos

### 1.2 Limitações do MVP a Resolver

| Limitação | Impacto no Usuário | Solução v2.0 |
|-----------|-------------------|--------------|
| Vanes verdes não detectadas | 15-20% dos usuários frustrados | Detecção por formato |
| Cores neutras (preto, branco) | Detecção imprecisa | ML independente de cor |
| Falsos positivos | Tempo perdido verificando | Modelo mais preciso |
| Dependência de calibração | Onboarding demorado | Detecção universal |

### 1.3 Objetivo da v2.0

Implementar detecção de flechas por **formato/shape** usando Machine Learning, eliminando a dependência de cores e funcionando com qualquer flecha.

---

## 2. Visão do Produto

### 2.1 Proposta de Valor v2.0

> "Encontre qualquer flecha, de qualquer cor, em segundos."

**Antes (v1.0):** Funciona bem com cores vibrantes, limitado com cores neutras/verdes.

**Depois (v2.0):** Funciona com qualquer flecha, independente de cor.

### 2.2 Objetivos

| Objetivo | Métrica | Meta |
|----------|---------|------|
| Detecção universal | Taxa de sucesso (todas as cores) | > 80% |
| Melhor precisão | Falsos positivos | < 10% |
| Performance mantida | FPS durante detecção | > 15 FPS |
| Conversão para premium | Upgrade rate | > 5% |

---

## 3. Funcionalidades da v2.0

### 3.1 Novas Features

#### F01 - Detecção por ML

**Descrição:** Modelo de Machine Learning treinado para reconhecer flechas pelo formato.

**Capacidades:**
- Detecta hastes de flecha (formato alongado fino)
- Detecta penas/vanes (formato triangular)
- Detecta nocks (formato específico)
- Funciona independente de cor

**Abordagem Técnica:**
- TensorFlow Lite para inferência mobile
- Modelo treinado com dataset de flechas em grama
- Object detection (não apenas classificação)

#### F02 - Modo Híbrido

**Descrição:** Combinar detecção por cor (v1.0) + ML (v2.0) para máxima eficácia.

**Fluxo:**
1. ML detecta candidatos por formato
2. Filtro de cor refina resultados (se perfil configurado)
3. Confiança combinada = mais precisão

**Benefício:** Reduz falsos positivos significativamente.

#### F03 - Modo Premium

**Descrição:** Monetização adicional com features avançadas.

**Features Premium:**
- Detecção ML ilimitada
- Sem anúncios
- Histórico de buscas com localização
- Suporte prioritário

**Modelo:**
- Gratuito: Detecção por cor (v1.0) + ML limitado (5 buscas/dia)
- Premium: R$9,90/mês ou R$79,90/ano

### 3.2 Melhorias em Features Existentes

| Feature | Melhoria |
|---------|----------|
| Onboarding | Opcional - funciona sem configurar cores |
| Overlay visual | Bounding box preciso ao redor da flecha |
| Sensibilidade | Ajuste separado para cor e formato |
| Performance | Otimizações com novo processamento |

---

## 4. Requisitos Técnicos de ML

### 4.1 Modelo de Machine Learning

#### Arquitetura

| Aspecto | Especificação |
|---------|---------------|
| Tipo | Object Detection |
| Arquitetura base | MobileNet SSD ou YOLOv5 nano |
| Framework | TensorFlow Lite |
| Tamanho do modelo | < 10MB (quantizado) |
| Classes | 1 (flecha) ou 3 (haste, vane, nock) |

#### Dataset Necessário

| Requisito | Quantidade |
|-----------|------------|
| Imagens de treino | 2.000 - 5.000 |
| Imagens de validação | 500 - 1.000 |
| Variações de grama | 10+ tipos |
| Variações de luz | Manhã, tarde, nublado, ensolarado |
| Variações de flecha | 20+ modelos diferentes |

#### Coleta de Dataset

**Fontes:**
1. **Beta testers do MVP** - Solicitar fotos de flechas no campo
2. **Clube parceiro** - Sessão de captura dedicada
3. **Aumento de dados** - Rotação, flip, ajuste de luz
4. **Sintético** - Flechas sobrepostas em fundos de grama

**Processo de Anotação:**
1. Ferramenta: LabelImg ou Roboflow
2. Formato: COCO ou Pascal VOC
3. Bounding boxes ao redor de cada flecha

### 4.2 Pipeline de ML

```
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Coleta    │ →  │  Anotação   │ →  │  Treino     │
│   Dataset   │    │  (Labels)   │    │  (Cloud)    │
└─────────────┘    └─────────────┘    └─────────────┘
                                             │
                                             ▼
┌─────────────┐    ┌─────────────┐    ┌─────────────┐
│   Deploy    │ ←  │  Quantizar  │ ←  │  Validar    │
│   (App)     │    │  (TFLite)   │    │  Métricas   │
└─────────────┘    └─────────────┘    └─────────────┘
```

### 4.3 Requisitos de Performance

| Métrica | Requisito | Justificativa |
|---------|-----------|---------------|
| Precisão (precision) | > 85% | Poucos falsos positivos |
| Recall | > 80% | Encontra a maioria das flechas |
| mAP@0.5 | > 75% | Métrica padrão de detecção |
| Inferência | < 100ms/frame | Tempo real viável |
| FPS resultante | > 10 FPS | Experiência fluida |

---

## 5. Arquitetura Técnica v2.0

```
┌─────────────────────────────────────────────────────────────┐
│                    ARROW FINDER v2.0                         │
├─────────────────────────────────────────────────────────────┤
│                                                              │
│  ┌─────────────────────────────────────────────────────┐    │
│  │                    UI Layer                          │    │
│  │              Flutter + Riverpod                      │    │
│  └─────────────────────────────────────────────────────┘    │
│                           │                                  │
│  ┌─────────────────────────────────────────────────────┐    │
│  │               Detection Engine                       │    │
│  ├──────────────────┬──────────────────────────────────┤    │
│  │   Color Detector │       ML Detector                │    │
│  │   (v1.0 code)    │   (TensorFlow Lite)              │    │
│  └────────┬─────────┴────────────┬─────────────────────┘    │
│           │                      │                           │
│  ┌────────┴──────────────────────┴─────────────────────┐    │
│  │              Fusion Layer                            │    │
│  │     (Combina resultados, calcula confiança)          │    │
│  └─────────────────────────────────────────────────────┘    │
│                           │                                  │
│  ┌─────────────────────────────────────────────────────┐    │
│  │            Native Platform Layer                     │    │
│  │   (Camera, TFLite runtime, GPU acceleration)         │    │
│  └─────────────────────────────────────────────────────┘    │
│                                                              │
└─────────────────────────────────────────────────────────────┘
```

### Pacotes Flutter Adicionais

| Pacote | Uso |
|--------|-----|
| tflite_flutter | Inferência TensorFlow Lite |
| tflite_flutter_helper | Pré/pós processamento |
| image | Manipulação de imagens |
| purchases_flutter | In-app purchases (Premium) |

---

## 6. User Stories v2.0

### US-V2-001: Detecção ML Básica

**Como** arqueiro com vanes verdes
**Quero** que o app detecte minhas flechas pelo formato
**Para** encontrá-las mesmo quando a cor se confunde com a grama

**Acceptance Criteria:**
- [ ] Detecta flechas independente da cor
- [ ] Mostra bounding box ao redor da flecha detectada
- [ ] Indica confiança da detecção (%)
- [ ] Funciona a > 10 FPS

### US-V2-002: Modo Híbrido

**Como** usuário que já configurou perfil de cores
**Quero** usar detecção por cor E por formato juntas
**Para** ter máxima precisão com mínimo de falsos positivos

**Acceptance Criteria:**
- [ ] Ativa automaticamente se perfil de cor existe
- [ ] Combina scores de cor e formato
- [ ] Prioriza resultados com ambas detecções
- [ ] Permite desativar modo híbrido

### US-V2-003: Upgrade para Premium

**Como** usuário frequente
**Quero** remover anúncios e ter ML ilimitado
**Para** melhor experiência sem interrupções

**Acceptance Criteria:**
- [ ] Opção de upgrade visível mas não intrusiva
- [ ] Suporta assinatura mensal e anual
- [ ] Restore purchases funciona
- [ ] Benefícios aplicam imediatamente

### US-V2-004: Limite de Uso Gratuito

**Como** product owner
**Quero** limitar uso de ML no plano gratuito
**Para** incentivar conversão para premium

**Acceptance Criteria:**
- [ ] Contador de buscas ML visível
- [ ] Limite de 5 buscas ML/dia no gratuito
- [ ] Reset diário às 00:00 local
- [ ] Detecção por cor permanece ilimitada

---

## 7. Estratégia de Implementação

### Fase 1: Preparação de ML

**Atividades:**
- Definir processo de coleta de dataset
- Configurar ambiente de treino (Google Colab / Cloud)
- Criar pipeline de anotação
- Recrutar beta testers para fotos

**Entregável:** Dataset inicial anotado (1000+ imagens)

### Fase 2: Treino e Validação

**Atividades:**
- Treinar modelo inicial
- Validar métricas (precision, recall, mAP)
- Iterar até atingir targets
- Quantizar para TFLite

**Entregável:** Modelo .tflite validado

### Fase 3: Integração no App

**Atividades:**
- Integrar TFLite no Flutter
- Implementar fusion layer
- Otimizar performance
- Testes em dispositivos variados

**Entregável:** Build com ML funcional

### Fase 4: Monetização

**Atividades:**
- Implementar in-app purchases
- Criar limite de uso gratuito
- Configurar analytics de conversão
- A/B test de pricing

**Entregável:** Sistema premium funcional

### Fase 5: Lançamento v2.0

**Atividades:**
- Beta com usuários premium existentes
- Correções finais
- Atualização nas stores
- Comunicação de nova versão

**Entregável:** v2.0 em produção

---

## 8. Riscos Específicos de ML

| Risco | Probabilidade | Impacto | Mitigação |
|-------|---------------|---------|-----------|
| Dataset insuficiente | Média | Alto | Parcerias com clubes, geração sintética |
| Modelo não atinge métricas | Média | Alto | Arquitetura alternativa, mais dados |
| Performance ruim em devices antigos | Alta | Médio | Modo ML apenas em devices compatíveis |
| Tamanho do app aumenta muito | Baixa | Médio | Download on-demand do modelo |
| Custo de treino alto | Baixa | Baixo | Google Colab free tier inicial |

---

## 9. Métricas de Sucesso v2.0

| Métrica | Meta | Comparação MVP |
|---------|------|----------------|
| Taxa de sucesso (todas cores) | > 80% | vs 70% (cores vibrantes) |
| Conversão para premium | > 5% | Nova métrica |
| NPS | > 50 | vs > 30 |
| Retenção D30 | > 50% | vs > 40% |
| Revenue mensal | R$5.000 | vs ads only |

---

## 10. Dependências e Pré-requisitos

### Para Iniciar v2.0

| Pré-requisito | Status |
|---------------|--------|
| MVP lançado e validado | Pendente |
| Base de 500+ usuários ativos | Pendente |
| Dataset de 1000+ imagens | Pendente |
| Conhecimento básico de TensorFlow | A desenvolver |

### Recursos Necessários

| Recurso | Estimativa |
|---------|------------|
| Tempo de desenvolvimento | TBD após MVP |
| Custo de treino (Cloud) | ~$50-100 |
| Tempo de coleta de dataset | TBD |

---

## 11. Alternativas Consideradas

### Alternativa 1: Usar API de ML na Nuvem

**Prós:**
- Modelo mais poderoso
- Updates sem app update

**Contras:**
- Requer internet
- Custo por requisição
- Latência inviável para tempo real

**Decisão:** Rejeitado - tempo real essencial

### Alternativa 2: Usar Modelo Pré-Treinado Genérico

**Prós:**
- Zero custo de treino
- Implementação rápida

**Contras:**
- Não otimizado para flechas
- Precisão provavelmente baixa

**Decisão:** Testar como baseline, mas treinar específico

### Alternativa 3: Edge Detection + Heurísticas

**Prós:**
- Sem ML, mais simples
- Funciona offline

**Contras:**
- Muitos falsos positivos
- Difícil ajustar para precisão

**Decisão:** Pode complementar ML, não substituir

---

## 12. Conclusão

A v2.0 com ML representa evolução natural do produto após validação do MVP. O investimento em Machine Learning resolve as principais limitações da detecção por cor e abre oportunidade de monetização premium.

**Recomendação:** Focar 100% no MVP primeiro. Coletar dados de uso e começar coleta de dataset paralelamente. Iniciar desenvolvimento de ML apenas após confirmar sucesso do MVP.

---

## Changelog

| Data | Versão | Alteração |
|------|--------|-----------|
| 2026-01-15 | 0.1 | Draft inicial |

---

*Documento gerado pelo Strategist Agent*
