# US-005: Gerenciar Perfis de Cores

**Epic:** Setup e Configuração
**Prioridade:** Should Have
**Complexidade:** 5 pontos
**Dependências:** US-002 (Criar Perfil)

---

## User Story

**Como** arqueiro com múltiplos conjuntos de flechas
**Quero** gerenciar vários perfis de cores
**Para** alternar facilmente entre diferentes flechas

---

## Contexto

Arqueiros frequentemente têm mais de um conjunto de flechas (treino vs competição, diferentes arcos, etc). O app deve permitir criar e gerenciar múltiplos perfis, facilitando a troca durante as sessões.

---

## Acceptance Criteria

### AC1: Listar Perfis
```gherkin
Given que o usuário está na tela principal
Then deve ver lista de todos os perfis criados
And cada perfil deve mostrar:
  - Nome do perfil
  - Preview das cores (círculos coloridos)
  - Indicador se é perfil padrão (★)
And a lista deve estar ordenada (padrão primeiro, depois alfabético)
```

### AC2: Perfil Padrão
```gherkin
Given que existem múltiplos perfis
When o usuário define um como padrão (longo toque > "Definir como padrão")
Then o perfil deve aparecer primeiro na lista
And deve ter indicador visual (★)
And ao abrir o app, este perfil é pré-selecionado
```

### AC3: Editar Perfil
```gherkin
Given que o usuário quer editar um perfil
When toca no ícone de edição ou faz longo toque > "Editar"
Then deve abrir tela de edição
And deve poder alterar:
  - Nome do perfil
  - Cores (adicionar, remover, ajustar)
  - Tolerância de cada cor
When salva
Then as alterações devem persistir
```

### AC4: Deletar Perfil
```gherkin
Given que o usuário quer deletar um perfil
When faz longo toque > "Excluir"
Then deve mostrar confirmação "Excluir perfil [nome]?"
When confirma
Then o perfil deve ser removido permanentemente
And deve voltar para lista (atualizada)
```

### AC5: Deletar Único Perfil
```gherkin
Given que existe apenas um perfil
When o usuário tenta deletar
Then deve permitir a exclusão
And deve mostrar tela vazia com CTA para criar perfil
```

### AC6: Limite de Perfis
```gherkin
Given que o usuário tem 10 perfis
When tenta criar mais um
Then deve mostrar mensagem "Limite de perfis atingido (10)"
And deve sugerir excluir perfis não utilizados
```

### AC7: Duplicar Perfil
```gherkin
Given que o usuário quer criar perfil similar
When faz longo toque > "Duplicar"
Then deve criar cópia com nome "[nome original] (cópia)"
And deve abrir tela de edição do novo perfil
```

### AC8: Tela Vazia
```gherkin
Given que não existem perfis
Then deve mostrar ilustração de estado vazio
And mensagem "Nenhum perfil criado"
And botão destacado "Criar primeiro perfil"
```

---

## Menu de Contexto (Longo Toque)

```
┌─────────────────────┐
│ ★ Definir padrão    │
├─────────────────────┤
│ ✏️ Editar           │
├─────────────────────┤
│ 📋 Duplicar         │
├─────────────────────┤
│ 🗑️ Excluir          │
└─────────────────────┘
```

---

## Technical Notes

### Estrutura de Dados

```dart
class ColorProfile {
  String id; // UUID
  String name;
  List<DetectedColor> colors;
  DateTime createdAt;
  DateTime updatedAt;
  bool isDefault;
}

class ProfileRepository {
  Future<List<ColorProfile>> getAll();
  Future<ColorProfile> getById(String id);
  Future<void> save(ColorProfile profile);
  Future<void> delete(String id);
  Future<void> setDefault(String id);
  Future<ColorProfile> duplicate(String id);
}
```

### Ordenação

```dart
profiles.sort((a, b) {
  if (a.isDefault) return -1;
  if (b.isDefault) return 1;
  return a.name.compareTo(b.name);
});
```

---

## UX Considerations

- Swipe para deletar (com confirmação)
- Animações ao adicionar/remover perfis
- Feedback visual ao definir padrão
- Undo após exclusão (snackbar com "Desfazer")

---

## Definition of Done

- [ ] Lista de perfis funciona corretamente
- [ ] Editar perfil funciona
- [ ] Deletar perfil funciona (com confirmação)
- [ ] Definir padrão funciona
- [ ] Duplicar perfil funciona
- [ ] Limite de perfis respeitado
- [ ] Tela vazia exibida corretamente
- [ ] Menu de contexto funciona
- [ ] Animações e feedback implementados

---

## Mockups Conceituais

### Lista de Perfis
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
│  ┌───────────────────────┐  │
│  │   Clube ABC           │  │
│  │   🟠 ⬛              │  │
│  └───────────────────────┘  │
│                             │
│      [ + Novo Perfil ]      │
│                             │
│ ═══════════════════════════ │
│ [         AD BANNER       ] │
└─────────────────────────────┘
```

### Tela Vazia
```
┌─────────────────────────────┐
│  🏹 Arrow Finder            │
├─────────────────────────────┤
│                             │
│                             │
│       [Ilustração]          │
│                             │
│   Nenhum perfil criado      │
│                             │
│   Crie um perfil para       │
│   começar a encontrar       │
│   suas flechas!             │
│                             │
│  [ + Criar Primeiro Perfil] │
│                             │
│                             │
└─────────────────────────────┘
```

---

*User Story criada pelo Strategist Agent*
