/// Estados possíveis do modo busca
enum SearchState {
  /// Não iniciado - aguardando início
  idle,

  /// Inicializando câmera e configurando detector
  starting,

  /// Buscando ativamente - processando frames
  active,

  /// Pausado pelo usuário ou sistema
  paused,

  /// Retomando após pausa/background
  resuming,

  /// Encerrando - limpando recursos
  stopping,
}

/// Extensão para verificar estados
extension SearchStateExtension on SearchState {
  bool get isRunning => this == SearchState.active;
  bool get canPause => this == SearchState.active;
  bool get canResume => this == SearchState.paused;
  bool get canStop => this == SearchState.active || this == SearchState.paused;
  bool get isTransitioning =>
      this == SearchState.starting ||
      this == SearchState.resuming ||
      this == SearchState.stopping;
}
