import 'dart:async';
import 'package:flutter/material.dart';

import '../../domain/performance_metrics.dart';

/// Indicador de condições de luz
///
/// Mostra avisos quando a iluminação não é ideal:
/// - Pouca luz (luminância < 50)
/// - Muita luz (luminância > 220)
///
/// Após 5 segundos em condições ruins, mostra dica adicional.
class LightConditionIndicator extends StatefulWidget {
  final PerformanceMetrics? metrics;

  const LightConditionIndicator({
    super.key,
    required this.metrics,
  });

  @override
  State<LightConditionIndicator> createState() => _LightConditionIndicatorState();
}

class _LightConditionIndicatorState extends State<LightConditionIndicator> {
  Timer? _tipTimer;
  bool _showTip = false;
  bool _wasBadLight = false;

  @override
  void didUpdateWidget(LightConditionIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    final isBadLight = widget.metrics != null &&
        (widget.metrics!.isLowLight || widget.metrics!.isOverexposed);

    if (isBadLight && !_wasBadLight) {
      // Começou condição ruim - iniciar timer para dica
      _tipTimer?.cancel();
      _tipTimer = Timer(const Duration(seconds: 5), () {
        if (mounted) {
          setState(() => _showTip = true);
        }
      });
    } else if (!isBadLight && _wasBadLight) {
      // Condição melhorou - resetar
      _tipTimer?.cancel();
      _showTip = false;
    }

    _wasBadLight = isBadLight;
  }

  @override
  void dispose() {
    _tipTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.metrics;
    if (metrics == null || metrics.isGoodLight) {
      return const SizedBox.shrink();
    }

    final isLowLight = metrics.isLowLight;
    final icon = isLowLight ? Icons.wb_cloudy : Icons.wb_sunny;
    final text = isLowLight ? 'Pouca luz' : 'Muita luz';
    final color = isLowLight ? Colors.amber : Colors.orange;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
          decoration: BoxDecoration(
            color: Colors.black.withOpacity(0.7),
            borderRadius: BorderRadius.circular(6),
          ),
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, color: color, size: 16),
              const SizedBox(width: 6),
              Text(
                text,
                style: TextStyle(
                  color: color,
                  fontSize: 12,
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
          ),
        ),
        if (_showTip) ...[
          const SizedBox(height: 4),
          Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.7),
              borderRadius: BorderRadius.circular(6),
            ),
            child: const Text(
              'Tente ajustar o angulo',
              style: TextStyle(
                color: Colors.white70,
                fontSize: 11,
              ),
            ),
          ),
        ],
      ],
    );
  }
}
