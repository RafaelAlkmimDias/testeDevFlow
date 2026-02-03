import 'package:flutter/material.dart';

import '../../domain/models/profile_color.dart';

/// Tela de lista de cores do perfil (AC10-AC11)
///
/// Widget stateless que exibe as cores adicionadas ao perfil e permite:
/// - Visualizar cores com preview e valores HSV
/// - Remover cores via swipe-to-delete ou ícone [X]
/// - Adicionar mais cores (até 5)
/// - Finalizar e ir para nomear perfil
class ColorListPage extends StatelessWidget {
  /// Lista de cores adicionadas ao perfil
  final List<ProfileColor> colors;

  /// Callback quando uma cor é removida
  final void Function(ProfileColor color) onRemoveColor;

  /// Callback para adicionar mais uma cor
  final VoidCallback onAddMore;

  /// Callback para finalizar e ir para nomear
  final VoidCallback onFinalize;

  /// Callback para voltar/descartar
  final VoidCallback onBack;

  /// Se pode adicionar mais cores (< 5)
  bool get canAddMore => colors.length < ColorProfile.maxColors;

  const ColorListPage({
    super.key,
    required this.colors,
    required this.onRemoveColor,
    required this.onAddMore,
    required this.onFinalize,
    required this.onBack,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text('Cores do Perfil (${colors.length}/${ColorProfile.maxColors})'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: onBack,
        ),
      ),
      body: Column(
        children: [
          // Lista de cores
          Expanded(
            child: colors.isEmpty
                ? const _EmptyState()
                : ListView.builder(
                    padding: const EdgeInsets.all(16),
                    itemCount: colors.length,
                    itemBuilder: (context, index) {
                      final color = colors[index];
                      return _ColorCard(
                        color: color,
                        onRemove: () => onRemoveColor(color),
                      );
                    },
                  ),
          ),

          // Botões de ação
          _buildActions(context),
        ],
      ),
    );
  }

  Widget _buildActions(BuildContext context) {
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Pergunta "Adicionar outra cor?" quando < 5
            if (canAddMore) ...[
              Text(
                'Adicionar outra cor?',
                style: Theme.of(context).textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
            ],

            // Info "Limite de 5 cores atingido" quando = 5
            if (!canAddMore)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 16),
                decoration: BoxDecoration(
                  color: Theme.of(context).colorScheme.primaryContainer,
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline,
                      color: Theme.of(context).colorScheme.onPrimaryContainer,
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Text(
                        'Limite de ${ColorProfile.maxColors} cores atingido',
                        style: TextStyle(
                          color: Theme.of(context).colorScheme.onPrimaryContainer,
                        ),
                      ),
                    ),
                  ],
                ),
              ),

            // Botões
            Row(
              children: [
                // Botão "SIM, MAIS UMA" (só aparece se < 5 cores)
                if (canAddMore)
                  Expanded(
                    child: OutlinedButton(
                      onPressed: onAddMore,
                      child: const Text('SIM, MAIS UMA'),
                    ),
                  ),
                if (canAddMore) const SizedBox(width: 16),

                // Botão "FINALIZAR"
                Expanded(
                  flex: canAddMore ? 1 : 2,
                  child: ElevatedButton(
                    onPressed: colors.isNotEmpty ? onFinalize : null,
                    child: const Text('FINALIZAR'),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Card de cor individual com swipe-to-delete
class _ColorCard extends StatelessWidget {
  final ProfileColor color;
  final VoidCallback onRemove;

  const _ColorCard({
    required this.color,
    required this.onRemove,
  });

  /// Exibe dialog de confirmação para remoção
  Future<bool> _confirmRemove(BuildContext context) async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Remover cor?'),
        content: Row(
          children: [
            Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: color.toColor(),
                borderRadius: BorderRadius.circular(8),
                border: Border.all(color: Colors.black12),
              ),
            ),
            const SizedBox(width: 16),
            const Expanded(
              child: Text('Esta cor será removida do perfil.'),
            ),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            style: TextButton.styleFrom(foregroundColor: Colors.red),
            child: const Text('REMOVER'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return Dismissible(
      key: Key(color.id),
      direction: DismissDirection.endToStart,
      background: Container(
        alignment: Alignment.centerRight,
        padding: const EdgeInsets.only(right: 20),
        margin: const EdgeInsets.only(bottom: 12),
        decoration: BoxDecoration(
          color: Colors.red,
          borderRadius: BorderRadius.circular(12),
        ),
        child: const Icon(Icons.delete, color: Colors.white),
      ),
      confirmDismiss: (_) => _confirmRemove(context),
      onDismissed: (_) => onRemove(),
      child: Card(
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          leading: Container(
            width: 48,
            height: 48,
            decoration: BoxDecoration(
              color: color.toColor(),
              borderRadius: BorderRadius.circular(8),
              border: Border.all(color: Colors.black12),
            ),
          ),
          title: Text(color.colorName),
          subtitle: Text(
            'H: ${color.h.toStringAsFixed(0)}° '
            'S: ${(color.s * 100).toStringAsFixed(0)}% '
            'V: ${(color.v * 100).toStringAsFixed(0)}%',
          ),
          trailing: IconButton(
            icon: const Icon(Icons.close),
            onPressed: () async {
              final confirm = await _confirmRemove(context);
              if (confirm) onRemove();
            },
          ),
        ),
      ),
    );
  }
}

/// Estado vazio quando não há cores
class _EmptyState extends StatelessWidget {
  const _EmptyState();

  @override
  Widget build(BuildContext context) {
    return Center(
      child: Padding(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.palette_outlined,
              size: 64,
              color: Theme.of(context).colorScheme.outline,
            ),
            const SizedBox(height: 16),
            Text(
              'Nenhuma cor adicionada',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
            const SizedBox(height: 8),
            Text(
              'Tire uma foto para extrair a primeira cor',
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
              textAlign: TextAlign.center,
            ),
          ],
        ),
      ),
    );
  }
}
