import 'dart:async';
import 'package:flutter/material.dart';

import '../../domain/performance_metrics.dart';

/// Indicador de performance (FPS)
///
/// Mostra FPS atual com cores indicativas:
/// - Verde: >= 15 FPS (bom)
/// - Amarelo: 10-14 FPS (warning)
/// - Vermelho: < 10 FPS (lento)
///
/// Após 5 segundos com FPS < 10, mostra aviso "Processamento lento".
class PerformanceIndicator extends StatefulWidget {
  final PerformanceMetrics? metrics;
  final bool showDetailed;

  const PerformanceIndicator({
    super.key,
    required this.metrics,
    this.showDetailed = false,
  });

  @override
  State<PerformanceIndicator> createState() => _PerformanceIndicatorState();
}

class _PerformanceIndicatorState extends State<PerformanceIndicator> {
  Timer? _slowWarningTimer;
  bool _showSlowWarning = false;
  int _consecutiveSlowFrames = 0;

  @override
  void didUpdateWidget(PerformanceIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);

    final metrics = widget.metrics;
    if (metrics == null) return;

    if (metrics.isSlowProcessing) {
      _consecutiveSlowFrames++;

      // Após ~5 segundos de processamento lento (considerando ~10 frames por segundo)
      if (_consecutiveSlowFrames >= 50 && !_showSlowWarning) {
        setState(() => _showSlowWarning = true);
      }
    } else {
      _consecutiveSlowFrames = 0;
      if (_showSlowWarning) {
        setState(() => _showSlowWarning = false);
      }
    }
  }

  @override
  void dispose() {
    _slowWarningTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final metrics = widget.metrics;
    if (metrics == null) {
      return _buildIndicator(0, Colors.grey);
    }

    final fps = metrics.averageFps;
    final color = _getFpsColor(fps);

    return Column(
      crossAxisAlignment: CrossAxisAlignment.end,
      mainAxisSize: MainAxisSize.min,
      children: [
        _buildIndicator(fps, color),
        if (_showSlowWarning) ...[
          const SizedBox(height: 4),
          _buildSlowWarning(),
        ],
      ],
    );
  }

  Widget _buildIndicator(double fps, Color color) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.black.withOpacity(0.7),
        borderRadius: BorderRadius.circular(6),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 8,
            height: 8,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
            ),
          ),
          const SizedBox(width: 6),
          Text(
            '${fps.toStringAsFixed(1)} FPS',
            style: TextStyle(
              color: color,
              fontSize: 12,
              fontWeight: FontWeight.w600,
              fontFeatures: const [FontFeature.tabularFigures()],
            ),
          ),
          if (widget.showDetailed && widget.metrics != null) ...[
            const SizedBox(width: 8),
            Text(
              '${widget.metrics!.lastProcessingTimeMs}ms',
              style: const TextStyle(
                color: Colors.white60,
                fontSize: 11,
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSlowWarning() {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
      decoration: BoxDecoration(
        color: Colors.red.withOpacity(0.8),
        borderRadius: BorderRadius.circular(6),
      ),
      child: const Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          Icon(Icons.warning_amber, color: Colors.white, size: 14),
          SizedBox(width: 6),
          Text(
            'Processamento lento',
            style: TextStyle(
              color: Colors.white,
              fontSize: 11,
              fontWeight: FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }

  Color _getFpsColor(double fps) {
    if (fps >= 15) {
      return const Color(0xFF4CAF50); // Green
    } else if (fps >= 10) {
      return const Color(0xFFFFEB3B); // Yellow
    } else {
      return const Color(0xFFF44336); // Red
    }
  }
}
