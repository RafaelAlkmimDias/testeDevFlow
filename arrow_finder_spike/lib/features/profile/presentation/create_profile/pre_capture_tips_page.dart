import 'package:flutter/material.dart';
import '../../domain/models/capture_tip.dart';
import '../widgets/tip_card.dart';

/// Tela de orientacoes pre-captura (AC1 da US-002)
///
/// Exibe dicas para o usuario antes de iniciar a captura de fotos,
/// garantindo melhor qualidade na extracao de cores.
class PreCaptureTipsPage extends StatelessWidget {
  final VoidCallback onContinue;

  const PreCaptureTipsPage({
    super.key,
    required this.onContinue,
  });

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Novo Perfil'),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(24.0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              // Header
              const _TipsHeader(),

              const SizedBox(height: 32),

              // Tips List
              Expanded(
                child: ListView.separated(
                  itemCount: preCaptureTips.length,
                  separatorBuilder: (context, index) => const SizedBox(height: 16),
                  itemBuilder: (context, index) {
                    return TipCard(tip: preCaptureTips[index]);
                  },
                ),
              ),

              const SizedBox(height: 24),

              // CTA Button
              ElevatedButton(
                onPressed: onContinue,
                child: const Text('ENTENDI, CAPTURAR'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _TipsHeader extends StatelessWidget {
  const _TipsHeader();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Column(
      children: [
        Icon(
          Icons.tips_and_updates_outlined,
          size: 64,
          color: theme.colorScheme.primary,
        ),
        const SizedBox(height: 16),
        Text(
          'Dicas para melhor deteccao',
          style: theme.textTheme.headlineSmall?.copyWith(
            fontWeight: FontWeight.bold,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          'Siga estas orientacoes para obter cores mais precisas',
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
          textAlign: TextAlign.center,
        ),
      ],
    );
  }
}
