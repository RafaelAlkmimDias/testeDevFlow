import 'package:flutter/material.dart';

import '../../domain/services/color_warning_service.dart';

/// Resultado do diálogo de aviso de cor
enum WarningDialogResult {
  /// Manter a cor (aceitar aviso)
  keep,

  /// Escolher outra cor (rejeitar e voltar para seleção)
  chooseAnother,

  /// Manter ambas as cores (para similarExists)
  keepBoth,

  /// Substituir cor anterior similar (para similarExists)
  replace,
}

/// Diálogo de aviso educado para cores problemáticas
///
/// Exibe avisos de forma não-alarmista, explicando o motivo
/// e oferecendo opções claras para o usuário decidir.
class ColorWarningDialog extends StatelessWidget {
  final ColorWarning warning;

  const ColorWarningDialog({
    super.key,
    required this.warning,
  });

  /// Exibe o diálogo e retorna o resultado
  static Future<WarningDialogResult?> show(
    BuildContext context,
    ColorWarning warning,
  ) {
    return showDialog<WarningDialogResult>(
      context: context,
      barrierDismissible: false,
      builder: (context) => ColorWarningDialog(warning: warning),
    );
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      title: Row(
        children: [
          Icon(
            _getIcon(),
            color: _getIconColor(context),
            size: 28,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              warning.title,
              style: const TextStyle(fontSize: 18),
            ),
          ),
        ],
      ),
      content: Text(
        warning.message,
        style: TextStyle(
          color: Theme.of(context).colorScheme.onSurfaceVariant,
          height: 1.4,
        ),
      ),
      actionsAlignment: MainAxisAlignment.end,
      actionsPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      actions: _buildActions(context),
    );
  }

  IconData _getIcon() {
    switch (warning.type) {
      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
        return Icons.info_outline;
      case ColorWarningType.achromatic:
        return Icons.contrast;
      case ColorWarningType.similarExists:
        return Icons.compare_arrows;
    }
  }

  Color _getIconColor(BuildContext context) {
    switch (warning.type) {
      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
        return Colors.orange;
      case ColorWarningType.achromatic:
        return Colors.grey;
      case ColorWarningType.similarExists:
        return Theme.of(context).colorScheme.primary;
    }
  }

  List<Widget> _buildActions(BuildContext context) {
    switch (warning.type) {
      case ColorWarningType.similarExists:
        // Diferentes ações para aviso de similaridade
        return [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, WarningDialogResult.replace),
            child: const Text('SUBSTITUIR ANTERIOR'),
          ),
          ElevatedButton(
            onPressed: () =>
                Navigator.pop(context, WarningDialogResult.keepBoth),
            child: const Text('MANTER AMBAS'),
          ),
        ];

      case ColorWarningType.achromatic:
        // Acromático é apenas informativo - botão único "Entendi"
        return [
          ElevatedButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.keep),
            child: const Text('ENTENDI'),
          ),
        ];

      case ColorWarningType.problematicGreen:
      case ColorWarningType.problematicBrown:
      default:
        // Verde/Marrom: padrão manter/escolher outra
        return [
          TextButton(
            onPressed: () =>
                Navigator.pop(context, WarningDialogResult.chooseAnother),
            child: const Text('ESCOLHER OUTRA'),
          ),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, WarningDialogResult.keep),
            child: const Text('SIM, MANTER'),
          ),
        ];
    }
  }
}
