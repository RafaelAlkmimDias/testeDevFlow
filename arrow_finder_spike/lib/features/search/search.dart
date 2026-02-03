/// Feature de busca/detecção em tempo real
///
/// Exporta os componentes públicos da feature.
library search;

// Domain
export 'domain/search_state.dart';
export 'domain/performance_metrics.dart';
export 'domain/search_mode_controller.dart';

// Data
export 'data/search_mode_controller_impl.dart';

// Presentation
export 'presentation/search_screen.dart';
export 'presentation/widgets/detection_overlay_painter.dart';
export 'presentation/widgets/light_condition_indicator.dart';
export 'presentation/widgets/performance_indicator.dart';
