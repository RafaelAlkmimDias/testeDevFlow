# FIX-002: Overflow Horizontal nos Chips de Cores

**Data:** 2026-01-28
**Arquivo:** `arrow_finder_spike/lib/main.dart`
**Severidade:** UI Bug

## Problema

O card "Cores Alvo" apresentava overflow horizontal à direita quando os chips de cores (Laranja, Vermelho, Amarelo) não cabiam na largura da tela.

## Causa

Os chips estavam em um `Row` widget que não permite quebra de linha automática.

## Solução

Substituído `Row` por `Wrap` widget que automaticamente quebra elementos para a próxima linha quando não há espaço horizontal.

## Código Alterado

**Antes:**
```dart
Row(
  children: [
    _ColorChip(color: Colors.orange, label: 'Laranja'),
    const SizedBox(width: 8),
    _ColorChip(color: Colors.red, label: 'Vermelho'),
    const SizedBox(width: 8),
    _ColorChip(color: Colors.yellow, label: 'Amarelo'),
  ],
),
```

**Depois:**
```dart
Wrap(
  spacing: 8,
  runSpacing: 8,
  children: const [
    _ColorChip(color: Colors.orange, label: 'Laranja'),
    _ColorChip(color: Colors.red, label: 'Vermelho'),
    _ColorChip(color: Colors.yellow, label: 'Amarelo'),
  ],
),
```

## Validação

```bash
cd arrow_finder_spike && flutter analyze
# No issues found!
```
