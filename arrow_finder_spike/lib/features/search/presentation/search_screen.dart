import 'dart:async';
import 'package:camera/camera.dart';
import 'package:flutter/material.dart';

import '../../detection/domain/models.dart' show DetectionResult;
import '../../profile/domain/models/profile_color.dart' show ColorProfile;
import '../data/search_mode_controller_impl.dart';
import '../domain/performance_metrics.dart';
import '../domain/search_mode_controller.dart';
import '../domain/search_state.dart';
import 'widgets/detection_overlay_painter.dart';
import 'widgets/light_condition_indicator.dart';
import 'widgets/performance_indicator.dart';

/// Tela principal do modo busca
///
/// Implementa:
/// - AC1: Iniciar busca com perfil
/// - AC3: Processamento de vídeo em tempo real
/// - AC4-5: Overlay visual com níveis de confiança
/// - AC6: Feedback tátil (via controller)
/// - AC7-8: Controles (pausar, sensibilidade)
/// - AC9-10: Encerrar busca
/// - AC11-12: Indicadores de performance e luz
/// - AC13: Rotação de dispositivo
/// - AC14: Handling de background
class SearchScreen extends StatefulWidget {
  final ColorProfile profile;

  const SearchScreen({
    super.key,
    required this.profile,
  });

  @override
  State<SearchScreen> createState() => _SearchScreenState();
}

class _SearchScreenState extends State<SearchScreen>
    with WidgetsBindingObserver, SingleTickerProviderStateMixin {
  late SearchModeController _controller;

  // Streams
  StreamSubscription<DetectionResult>? _detectionSub;
  StreamSubscription<PerformanceMetrics>? _metricsSub;

  // State
  DetectionResult? _lastResult;
  PerformanceMetrics? _lastMetrics;
  double _sensitivity = 0.5;
  bool _wasActiveBeforeBackground = false;
  bool _showResumingIndicator = false;

  // Animation
  late AnimationController _pulseController;
  late Animation<double> _pulseAnimation;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);

    // Setup pulse animation
    _pulseController = AnimationController(
      duration: const Duration(milliseconds: 800),
      vsync: this,
    )..repeat(reverse: true);

    _pulseAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(parent: _pulseController, curve: Curves.easeInOut),
    );

    // Initialize controller and start search
    _controller = SearchModeControllerImpl();
    _setupStreams();
    _startSearch();
  }

  void _setupStreams() {
    _detectionSub = _controller.detectionResults.listen((result) {
      if (mounted) {
        setState(() => _lastResult = result);
      }
    });

    _metricsSub = _controller.performanceMetrics.listen((metrics) {
      if (mounted) {
        setState(() => _lastMetrics = metrics);
      }
    });
  }

  Future<void> _startSearch() async {
    try {
      await _controller.startSearch(widget.profile);
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao iniciar busca: $e'),
            backgroundColor: Colors.red,
          ),
        );
        Navigator.of(context).pop();
      }
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // AC14: Background handling
    switch (state) {
      case AppLifecycleState.paused:
      case AppLifecycleState.inactive:
        if (_controller.state == SearchState.active) {
          _controller.pauseSearch();
          _wasActiveBeforeBackground = true;
        }
        break;

      case AppLifecycleState.resumed:
        if (_wasActiveBeforeBackground) {
          _showResumingIndicator = true;
          _controller.resumeSearch();
          _wasActiveBeforeBackground = false;

          // Esconder indicador após 1 segundo
          Future.delayed(const Duration(seconds: 1), () {
            if (mounted) {
              setState(() => _showResumingIndicator = false);
            }
          });
        }
        break;

      default:
        break;
    }
  }

  void _onPauseResume() {
    if (_controller.state == SearchState.active) {
      _controller.pauseSearch();
    } else if (_controller.state == SearchState.paused) {
      _controller.resumeSearch();
    }
  }

  void _onFoundIt() async {
    // AC9: Encerrar busca com sucesso
    await _controller.stopSearch(found: true);

    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Row(
            children: [
              Text('Flecha encontrada!'),
            ],
          ),
          backgroundColor: Colors.green,
          duration: Duration(seconds: 2),
        ),
      );
      Navigator.of(context).pop(true);
    }
  }

  void _onCancel() async {
    // AC10: Confirmar cancelamento
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Encerrar busca?'),
        content: const Text('Deseja realmente encerrar a busca?'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CONTINUAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('ENCERRAR'),
          ),
        ],
      ),
    );

    if (confirmed == true) {
      await _controller.stopSearch(found: false);
      if (mounted) {
        Navigator.of(context).pop(false);
      }
    }
  }

  void _onSensitivityChanged(double value) {
    setState(() => _sensitivity = value);
    _controller.updateSensitivity(value);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _detectionSub?.cancel();
    _metricsSub?.cancel();
    _pulseController.dispose();
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: false,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          _onCancel();
        }
      },
      child: Scaffold(
        backgroundColor: Colors.black,
        body: SafeArea(
          child: Stack(
            fit: StackFit.expand,
            children: [
              // Camera preview
              _buildCameraPreview(),

              // Detection overlays
              _buildOverlays(),

              // Status bar (top)
              _buildStatusBar(),

              // Controls (bottom)
              _buildControls(),

              // Resuming indicator
              if (_showResumingIndicator) _buildResumingIndicator(),

              // Loading state
              if (_controller.state == SearchState.starting)
                _buildLoadingOverlay(),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildCameraPreview() {
    return ValueListenableBuilder<SearchState>(
      valueListenable: _controller.stateNotifier,
      builder: (context, state, child) {
        final camera = _controller.cameraController;

        if (camera == null || !camera.value.isInitialized) {
          return const Center(
            child: CircularProgressIndicator(color: Colors.white),
          );
        }

        return Center(
          child: AspectRatio(
            aspectRatio: camera.value.aspectRatio,
            child: CameraPreview(camera),
          ),
        );
      },
    );
  }

  Widget _buildOverlays() {
    final camera = _controller.cameraController;
    if (camera == null || !camera.value.isInitialized) {
      return const SizedBox.shrink();
    }

    final result = _lastResult;
    if (result == null || result.regions.isEmpty) {
      return const SizedBox.shrink();
    }

    final previewSize = camera.value.previewSize;
    final frameWidth = result.frameWidth ?? previewSize?.width.toInt() ?? 640;
    final frameHeight = result.frameHeight ?? previewSize?.height.toInt() ?? 480;
    final sensorOrientation = camera.description.sensorOrientation;

    return Center(
      child: AspectRatio(
        aspectRatio: camera.value.aspectRatio,
        child: AnimatedBuilder(
          animation: _pulseAnimation,
          builder: (context, child) {
            return CustomPaint(
              painter: DetectionOverlayPainter(
                regions: result.regions,
                frameWidth: frameWidth,
                frameHeight: frameHeight,
                sensorOrientation: sensorOrientation,
                animationValue: _pulseAnimation.value,
              ),
            );
          },
        ),
      ),
    );
  }

  Widget _buildStatusBar() {
    return Positioned(
      top: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.topCenter,
            end: Alignment.bottomCenter,
            colors: [
              Colors.black.withOpacity(0.7),
              Colors.transparent,
            ],
          ),
        ),
        child: Row(
          children: [
            // Back button
            IconButton(
              icon: const Icon(Icons.arrow_back, color: Colors.white),
              onPressed: _onCancel,
            ),

            // Profile name
            Expanded(
              child: Text(
                'Buscando: ${widget.profile.name}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 16,
                  fontWeight: FontWeight.w500,
                ),
                overflow: TextOverflow.ellipsis,
              ),
            ),

            // Detection count
            if (_lastResult != null && _lastResult!.regions.isNotEmpty)
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: Colors.green.withOpacity(0.8),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '${_lastResult!.regions.length}',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 12,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
          ],
        ),
      ),
    );
  }

  Widget _buildControls() {
    return Positioned(
      bottom: 0,
      left: 0,
      right: 0,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          gradient: LinearGradient(
            begin: Alignment.bottomCenter,
            end: Alignment.topCenter,
            colors: [
              Colors.black.withOpacity(0.9),
              Colors.black.withOpacity(0.5),
              Colors.transparent,
            ],
          ),
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            // Indicators row
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                LightConditionIndicator(metrics: _lastMetrics),
                PerformanceIndicator(metrics: _lastMetrics),
              ],
            ),

            const SizedBox(height: 16),

            // Sensitivity slider
            Row(
              children: [
                const Icon(Icons.tune, color: Colors.white70, size: 20),
                const SizedBox(width: 8),
                const Text(
                  'Sensibilidade',
                  style: TextStyle(color: Colors.white70, fontSize: 13),
                ),
                Expanded(
                  child: Slider(
                    value: _sensitivity,
                    onChanged: _onSensitivityChanged,
                    min: 0.1,
                    max: 1.0,
                    activeColor: Colors.orange,
                    inactiveColor: Colors.white24,
                  ),
                ),
                SizedBox(
                  width: 40,
                  child: Text(
                    '${(_sensitivity * 100).toInt()}%',
                    style: const TextStyle(
                      color: Colors.white,
                      fontSize: 13,
                      fontWeight: FontWeight.w600,
                    ),
                    textAlign: TextAlign.right,
                  ),
                ),
              ],
            ),

            const SizedBox(height: 12),

            // Action buttons
            Row(
              children: [
                // Pause/Resume button
                Expanded(
                  child: ValueListenableBuilder<SearchState>(
                    valueListenable: _controller.stateNotifier,
                    builder: (context, state, child) {
                      final isPaused = state == SearchState.paused;
                      final isActive = state == SearchState.active;

                      return ElevatedButton.icon(
                        onPressed: (isActive || isPaused) ? _onPauseResume : null,
                        icon: Icon(isPaused ? Icons.play_arrow : Icons.pause),
                        label: Text(isPaused ? 'Retomar' : 'Pausar'),
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.white24,
                          foregroundColor: Colors.white,
                          padding: const EdgeInsets.symmetric(vertical: 14),
                        ),
                      );
                    },
                  ),
                ),

                const SizedBox(width: 12),

                // Found it button
                Expanded(
                  flex: 2,
                  child: ElevatedButton.icon(
                    onPressed: _onFoundIt,
                    icon: const Icon(Icons.check_circle),
                    label: const Text('Encontrei!'),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: Colors.green,
                      foregroundColor: Colors.white,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResumingIndicator() {
    return Container(
      color: Colors.black54,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.white),
            SizedBox(height: 16),
            Text(
              'Retomando busca...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLoadingOverlay() {
    return Container(
      color: Colors.black87,
      child: const Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            CircularProgressIndicator(color: Colors.orange),
            SizedBox(height: 16),
            Text(
              'Iniciando camera...',
              style: TextStyle(
                color: Colors.white,
                fontSize: 16,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
