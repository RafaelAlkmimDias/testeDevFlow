# US-004: Ajuste de Sensibilidade

**Epic:** Core Feature
**Prioridade:** Should Have
**Complexidade:** 3 pontos
**Dependências:** US-003 (Detecção em Tempo Real)

---

## User Story

**Como** usuário em busca de flecha
**Quero** ajustar a sensibilidade da detecção durante a busca
**Para** reduzir falsos positivos ou encontrar flechas em condições difíceis

---

## Contexto

Diferentes condições (tipo de grama, iluminação, cor das flechas) exigem diferentes níveis de sensibilidade. Sensibilidade alta detecta mais, mas gera mais falsos positivos. Sensibilidade baixa é mais precisa, mas pode perder flechas.

---

## Acceptance Criteria

### AC1: Slider de Sensibilidade
```gherkin
Given que o modo busca está ativo
Then deve haver slider de sensibilidade visível na tela
And o slider deve ter valores de 0% a 100%
And deve mostrar valor atual
```

### AC2: Ajuste em Tempo Real
```gherkin
Given que o usuário move o slider
When o valor muda
Then a detecção deve aplicar nova sensibilidade imediatamente
And não deve reiniciar a câmera ou piscar
```

### AC3: Presets de Sensibilidade
```gherkin
Given que o slider está visível
Then deve haver labels/marcadores para:
  - "Baixa" (25%)
  - "Média" (50%) - padrão
  - "Alta" (75%)
  - "Muito Alta" (100%)
And tocar no label deve mover slider para o preset
```

### AC4: Persistência de Configuração
```gherkin
Given que o usuário ajustou a sensibilidade para 70%
When encerra a busca
And inicia nova busca (mesmo ou outro perfil)
Then a sensibilidade deve estar em 70% (último valor usado)
```

### AC5: Reset para Padrão
```gherkin
Given que o usuário quer resetar
When toca no valor atual (ex: "70%")
Then deve aparecer opção "Resetar para 50%"
When confirma
Then slider volta para 50%
```

### AC6: Feedback Visual do Impacto
```gherkin
Given que o usuário aumenta a sensibilidade
Then pode haver mais regiões detectadas
And o usuário deve perceber a mudança visualmente
Given que o usuário diminui a sensibilidade
Then pode haver menos regiões detectadas
```

---

## Impacto da Sensibilidade no Algoritmo

### Como Funciona

| Sensibilidade | Tolerância HSV | Resultado |
|---------------|----------------|-----------|
| Baixa (25%) | ± 5° H, ± 10% S/V | Muito preciso, pode perder flechas |
| Média (50%) | ± 15° H, ± 20% S/V | Balanceado |
| Alta (75%) | ± 25° H, ± 30% S/V | Mais detecções, mais falsos positivos |
| Muito Alta (100%) | ± 35° H, ± 40% S/V | Detecta quase tudo da cor |

### Fórmula
```
tolerância_efetiva = tolerância_base × (sensibilidade / 50)

Onde:
- tolerância_base é definida no perfil de cor
- sensibilidade é o valor do slider (0-100)
```

---

## Technical Notes

### Implementação do Slider

```dart
class SensitivitySlider extends StatelessWidget {
  final double value; // 0.0 - 1.0
  final ValueChanged<double> onChanged;

  // Presets
  static const double low = 0.25;
  static const double medium = 0.50;
  static const double high = 0.75;
  static const double veryHigh = 1.0;
}
```

### Persistência

- Salvar em SharedPreferences/Hive
- Key: `detection_sensitivity`
- Valor padrão: 0.5 (50%)

---

## UX Considerations

- Slider deve ser acessível sem obstruir a câmera
- Feedback tátil ao passar pelos presets
- Considerar gestos alternativos (pinch to adjust?)
- Tooltip explicando o que sensibilidade faz (primeira vez)

---

## Definition of Done

- [ ] Slider visível e funcional durante busca
- [ ] Ajuste aplica imediatamente
- [ ] Presets funcionam
- [ ] Valor persiste entre sessões
- [ ] Reset para padrão funciona
- [ ] Testado em diferentes condições

---

## Mockup Conceitual

```
┌─────────────────────────────┐
│         [CAMERA]            │
│                             │
├─────────────────────────────┤
│                             │
│  Sensibilidade:             │
│                             │
│  Baixa ──●────────── Alta   │
│           50%               │
│                             │
│  [Resetar para padrão]      │
│                             │
└─────────────────────────────┘
```

---

*User Story criada pelo Strategist Agent*
