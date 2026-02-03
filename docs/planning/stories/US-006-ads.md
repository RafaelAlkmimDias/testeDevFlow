# US-006: Exibição de Anúncios

**Epic:** Monetização
**Prioridade:** Must Have
**Complexidade:** 3 pontos
**Dependências:** Nenhuma (pode ser implementada em paralelo)

---

## User Story

**Como** product owner
**Quero** exibir anúncios não intrusivos no app
**Para** gerar receita e manter o app gratuito

---

## Contexto

O modelo de monetização do MVP é gratuito com anúncios. Os ads devem gerar receita sem prejudicar a experiência do usuário ou interferir na funcionalidade principal (detecção de flechas).

---

## Acceptance Criteria

### AC1: Banner na Tela Principal
```gherkin
Given que o usuário está na tela de lista de perfis
Then deve exibir banner de anúncio na parte inferior
And o banner não deve cobrir conteúdo importante
And o banner deve ter tamanho padrão (320x50 ou adaptive)
```

### AC2: Sem Ads Durante Busca
```gherkin
Given que o usuário está no modo busca (câmera ativa)
Then NÃO deve exibir nenhum anúncio
And a experiência deve ser 100% focada na detecção
```

### AC3: Intersticial ao Encerrar Busca
```gherkin
Given que o usuário encerrou uma busca (tocou "Encontrei!" ou cancelou)
Then PODE exibir anúncio intersticial
But apenas 1x por sessão de busca
And com frequência máxima de 1x a cada 5 minutos
And deve ter botão de fechar visível após 5 segundos
```

### AC4: Respeitar Configurações de Privacidade
```gherkin
Given que o dispositivo tem App Tracking Transparency (iOS)
When o usuário não autoriza tracking
Then deve exibir anúncios não personalizados
And deve respeitar a escolha do usuário
```

### AC5: Fallback Sem Conexão
```gherkin
Given que não há conexão com internet
When tentaria exibir anúncio
Then deve simplesmente não exibir nada
And não deve mostrar erro ou espaço vazio
```

### AC6: Carregamento de Ads
```gherkin
Given que o app está carregando
When os anúncios ainda não carregaram
Then não deve travar ou atrasar o app
And o espaço do banner pode ficar vazio temporariamente
```

---

## Tipos de Anúncios

| Tipo | Local | Frequência | Intrusividade |
|------|-------|------------|---------------|
| Banner | Tela principal | Sempre visível | Baixa |
| Intersticial | Após busca | Máx 1x/5min | Média |

### Anúncios NÃO Permitidos

- ❌ Ads durante modo busca
- ❌ Ads que cobrem conteúdo
- ❌ Ads com som automático
- ❌ Ads que simulam interface do app
- ❌ Pop-ups inesperados

---

## Technical Notes

### SDK Sugerido

```yaml
dependencies:
  google_mobile_ads: ^3.0.0
```

### Configuração AdMob

```dart
// IDs de teste (substituir em produção)
class AdConfig {
  static const String bannerAdUnitId = 'ca-app-pub-3940256099942544/6300978111';
  static const String interstitialAdUnitId = 'ca-app-pub-3940256099942544/1033173712';

  static const Duration interstitialCooldown = Duration(minutes: 5);
}
```

### Gerenciamento de Estado

```dart
class AdManager {
  BannerAd? _bannerAd;
  InterstitialAd? _interstitialAd;
  DateTime? _lastInterstitialShown;

  bool canShowInterstitial() {
    if (_lastInterstitialShown == null) return true;
    return DateTime.now().difference(_lastInterstitialShown!)
           > AdConfig.interstitialCooldown;
  }

  Future<void> showInterstitialIfAllowed() async {
    if (canShowInterstitial() && _interstitialAd != null) {
      await _interstitialAd!.show();
      _lastInterstitialShown = DateTime.now();
    }
  }
}
```

---

## Métricas a Rastrear

| Métrica | Ferramenta | Objetivo |
|---------|------------|----------|
| Impressões de banner | AdMob | Baseline |
| CTR de banner | AdMob | > 0.5% |
| Fill rate | AdMob | > 90% |
| eCPM | AdMob | Monitorar |
| Interstitial completion | AdMob | > 70% |

---

## Compliance

### LGPD/GDPR

- Exibir consentimento de privacidade no primeiro uso
- Permitir opt-out de anúncios personalizados
- Documentar uso de dados em política de privacidade

### App Store Guidelines

- Seguir políticas de anúncios da Apple
- Não usar anúncios enganosos
- Não simular interface nativa

### Google Play Policies

- Seguir política de anúncios do Google
- Identificar claramente anúncios como tal
- Não cobrir funcionalidade do app

---

## Definition of Done

- [ ] Banner exibido na tela principal
- [ ] Sem ads durante modo busca
- [ ] Intersticial funciona com frequência limitada
- [ ] Respeita privacidade do usuário
- [ ] Funciona offline (sem erro)
- [ ] IDs de teste substituídos por produção
- [ ] Métricas sendo rastreadas
- [ ] Compliance verificado

---

## Mockup Conceitual

### Tela Principal com Banner
```
┌─────────────────────────────┐
│  🏹 Arrow Finder            │
├─────────────────────────────┤
│                             │
│  Meus Perfis                │
│                             │
│  ┌───────────────────────┐  │
│  │ ★ Easton Carbon       │  │
│  │   🔴 🟡 ⚪            │  │
│  └───────────────────────┘  │
│                             │
│  ┌───────────────────────┐  │
│  │   Flechas de Treino   │  │
│  │   🔵 🟢              │  │
│  └───────────────────────┘  │
│                             │
│      [ + Novo Perfil ]      │
│                             │
├─────────────────────────────┤
│ ┌─────────────────────────┐ │
│ │    BANNER PUBLICITÁRIO  │ │
│ │        (320x50)         │ │
│ └─────────────────────────┘ │
└─────────────────────────────┘
```

### Modo Busca (SEM ADS)
```
┌─────────────────────────────┐
│ Buscando: Easton Carbon  ← │
├─────────────────────────────┤
│                             │
│  ┌───────────────────────┐  │
│  │                       │  │
│  │   [CAMERA FEED]       │  │
│  │                       │  │
│  │   100% foco na busca  │  │
│  │   Nenhum anúncio      │  │
│  │                       │  │
│  └───────────────────────┘  │
│                             │
│  Sensibilidade: ████░░ 70%  │
│                             │
│  [⏸ Pausar]  [✓ Encontrei!] │
└─────────────────────────────┘
```

---

*User Story criada pelo Strategist Agent*
