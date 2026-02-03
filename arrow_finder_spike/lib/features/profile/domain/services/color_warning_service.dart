import '../models/profile_color.dart';

/// Tipos de aviso para cores (ordenados por prioridade)
///
/// A prioridade define a ordem em que os avisos são mostrados ao usuário:
/// 1. similarExists - Prevenção de duplicatas (mais importante)
/// 2. problematicGreen - Verde/grama comum em ambientes outdoor
/// 3. problematicBrown - Marrom/terra também comum outdoor
/// 4. achromatic - Informativo apenas (menor impacto)
enum ColorWarningType {
  similarExists, // Priority 1
  problematicGreen, // Priority 2
  problematicBrown, // Priority 3
  achromatic; // Priority 4

  /// Retorna a prioridade (menor = mais importante)
  int get priority => index;
}

/// Aviso de cor para exibição ao usuário
class ColorWarning {
  final ColorWarningType type;
  final String title;
  final String message;
  final bool isBlocking; // false = apenas informativo

  const ColorWarning({
    required this.type,
    required this.title,
    required this.message,
    this.isBlocking = false,
  });

  @override
  String toString() => 'ColorWarning(type: $type, title: $title)';
}

/// Serviço de validação e avisos para cores
///
/// Detecta cores problemáticas (verde/marrom que podem confundir com natureza),
/// cores acromáticas (preto/branco/cinza sensíveis à luz) e
/// cores similares já existentes no perfil.
class ColorWarningService {
  /// Ranges HSV para cores problemáticas
  static const _greenRange = (
    hMin: 60.0,
    hMax: 150.0,
    sMin: 0.30,
    sMax: 1.0,
    vMin: 0.20,
    vMax: 0.80,
  );

  static const _brownRange = (
    hMin: 15.0,
    hMax: 40.0,
    sMin: 0.30,
    sMax: 0.70,
    vMin: 0.20,
    vMax: 0.60,
  );

  /// Verifica se a cor gera avisos
  ///
  /// Retorna lista de avisos ORDENADOS por prioridade (priority 1 primeiro).
  /// [color] é a cor sendo adicionada.
  /// [existingColors] são as cores já no perfil (para verificar similaridade).
  List<ColorWarning> checkWarnings(
    ProfileColor color,
    List<ProfileColor> existingColors,
  ) {
    final warnings = <ColorWarning>[];

    // 1. Verificar cor similar existente (AC7) - PRIORITY 1
    for (final existing in existingColors) {
      if (color.isSimilarTo(existing)) {
        warnings.add(const ColorWarning(
          type: ColorWarningType.similarExists,
          title: 'Cor similar encontrada',
          message: 'Uma cor muito parecida já existe no perfil.\n\n'
              'Deseja manter ambas ou substituir a anterior?',
          isBlocking: false,
        ));
        break; // Only one similarity warning needed
      }
    }

    // 2. Verificar verde problemático (AC8) - PRIORITY 2
    if (_isInGreenRange(color)) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.problematicGreen,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons encontrados na natureza '
            '(grama, folhas). A detecção pode ser menos precisa em alguns ambientes.\n\n'
            'Deseja manter essa cor mesmo assim?',
        isBlocking: false,
      ));
    }

    // 3. Verificar marrom problemático (AC8) - PRIORITY 3
    if (_isInBrownRange(color)) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.problematicBrown,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons de terra ou madeira. '
            'A detecção pode ser menos precisa em alguns ambientes.\n\n'
            'Deseja manter essa cor mesmo assim?',
        isBlocking: false,
      ));
    }

    // 4. Verificar cor acromática (AC9) - PRIORITY 4 (informational)
    if (color.isAchromatic) {
      warnings.add(const ColorWarning(
        type: ColorWarningType.achromatic,
        title: 'Cor em tons neutros',
        message: 'Cores em tons de preto, branco ou cinza podem ter '
            'detecção menos precisa devido a variações de luz e sombra.',
        isBlocking: false,
      ));
    }

    // Sort by priority (já deveria estar em ordem, mas explícito para clareza)
    warnings.sort((a, b) => a.type.priority.compareTo(b.type.priority));

    return warnings;
  }

  /// Verifica se a cor está no range de verde problemático
  ///
  /// Range: H=60-150°, S>30%, V=20-80%
  /// Usa comparação INCLUSIVA (>= e <=) para boundaries
  bool _isInGreenRange(ProfileColor color) {
    // Cores acromáticas não são verdes (S muito baixo)
    if (color.isAchromatic) return false;

    return color.h >= _greenRange.hMin &&
        color.h <= _greenRange.hMax &&
        color.s >= _greenRange.sMin &&
        color.s <= _greenRange.sMax &&
        color.v >= _greenRange.vMin &&
        color.v <= _greenRange.vMax;
  }

  /// Verifica se a cor está no range de marrom problemático
  ///
  /// Range: H=15-40°, S=30-70%, V=20-60%
  /// Usa comparação INCLUSIVA (>= e <=) para boundaries
  bool _isInBrownRange(ProfileColor color) {
    // Cores acromáticas não são marrons (S muito baixo)
    if (color.isAchromatic) return false;

    return color.h >= _brownRange.hMin &&
        color.h <= _brownRange.hMax &&
        color.s >= _brownRange.sMin &&
        color.s <= _brownRange.sMax &&
        color.v >= _brownRange.vMin &&
        color.v <= _brownRange.vMax;
  }

  /// Verifica se a cor é verde problemático (para uso externo/testes)
  bool isProblematicGreen(ProfileColor color) => _isInGreenRange(color);

  /// Verifica se a cor é marrom problemático (para uso externo/testes)
  bool isProblematicBrown(ProfileColor color) => _isInBrownRange(color);
}
