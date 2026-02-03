import 'package:camera/camera.dart';
import 'package:flutter/foundation.dart';

import '../../detection/domain/models.dart' show DetectionResult;
import '../../profile/domain/models/profile_color.dart' show ColorProfile;
import 'performance_metrics.dart';
import 'search_state.dart';

/// Controller abstrato para gerenciar o estado do modo busca
///
/// Responsável por:
/// - Gerenciar ciclo de vida da câmera
/// - Processar frames via detector nativo
/// - Gerenciar estado da busca (idle, active, paused, etc)
/// - Emitir resultados de detecção e métricas
/// - Controlar feedback tátil (vibração)
abstract class SearchModeController {
  /// Estado atual da busca
  SearchState get state;

  /// Notifier para observar mudanças de estado
  ValueNotifier<SearchState> get stateNotifier;

  /// Controller da câmera para preview
  CameraController? get cameraController;

  /// Stream de resultados de detecção
  Stream<DetectionResult> get detectionResults;

  /// Stream de métricas de performance
  Stream<PerformanceMetrics> get performanceMetrics;

  /// Perfil ativo (null se não iniciado)
  ColorProfile? get activeProfile;

  /// Sensibilidade atual (0.0 - 1.0)
  double get sensitivity;

  /// Inicia a busca com um perfil
  ///
  /// Inicializa a câmera, configura o detector nativo com as cores
  /// do perfil e começa a processar frames.
  Future<void> startSearch(ColorProfile profile);

  /// Pausa a busca (user-initiated ou background)
  ///
  /// Para o processamento de frames mas mantém a câmera ativa.
  Future<void> pauseSearch();

  /// Retoma a busca após pausa
  Future<void> resumeSearch();

  /// Encerra a busca completamente
  ///
  /// Se [found] é true, registra evento "arrow_found".
  /// Libera câmera e recursos.
  Future<void> stopSearch({bool found = false});

  /// Atualiza sensibilidade em tempo real
  Future<void> updateSensitivity(double value);

  /// Libera todos os recursos
  void dispose();
}
