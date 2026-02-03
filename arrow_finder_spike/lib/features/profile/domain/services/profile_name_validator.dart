/// Validador de nome de perfil (ADR-004 D19)
///
/// Regras:
/// - Mínimo: 1 caractere (após sanitização)
/// - Máximo: 30 caracteres
/// - Permitido: Letras (com acentos), números, espaço, hífen, #
/// - Não permitido: Emoji, caracteres especiais, invisíveis
///
/// Exemplos válidos:
/// - "Flechas 2024"
/// - "Competição João"
/// - "Carbon-One"
/// - "Flecha #1"
///
/// Exemplos inválidos:
/// - "🏹 Competição" (emoji não permitido)
/// - "user@email" (@ não permitido)
class ProfileNameValidator {
  /// Comprimento mínimo do nome (após sanitização)
  static const int minLength = 1;

  /// Comprimento máximo do nome
  static const int maxLength = 30;

  /// Caracteres permitidos: letras (com acentos), números, espaço, hífen, #
  ///
  /// Inclui Latin-1 Supplement (À-ÿ) para acentos em português
  static final RegExp _allowedPattern = RegExp(r'^[a-zA-ZÀ-ÿ0-9\s\-#]+$');

  /// Caracteres invisíveis a remover:
  /// - Zero-width spaces (U+200B-U+200D)
  /// - BOM (U+FEFF)
  /// - Soft hyphen (U+00AD)
  /// - RTL/LTR markers (U+200E, U+200F)
  /// - Embedding controls (U+202A-U+202E)
  static final RegExp _invisibleChars = RegExp(
    r'[\u200B-\u200D\uFEFF\u00AD\u200E\u200F\u202A-\u202E]',
  );

  /// Espaços múltiplos consecutivos
  static final RegExp _multipleSpaces = RegExp(r'\s{2,}');

  /// Valida um nome de perfil
  ///
  /// Retorna [ValidationResult] com:
  /// - `isValid`: true se o nome é válido
  /// - `sanitizedValue`: nome sanitizado (se válido)
  /// - `errorMessage`: mensagem de erro (se inválido)
  /// - `errorType`: tipo do erro (se inválido)
  ValidationResult validate(String? input) {
    // 1. Verificar null/vazio
    if (input == null || input.isEmpty) {
      return const ValidationResult.invalid(
        'Digite um nome para o perfil',
        ProfileNameError.empty,
      );
    }

    // 2. Sanitizar
    final sanitized = sanitize(input);

    // 3. Verificar se ficou vazio após sanitização
    if (sanitized.isEmpty) {
      return const ValidationResult.invalid(
        'Digite um nome para o perfil',
        ProfileNameError.empty,
      );
    }

    // 4. Verificar comprimento máximo
    if (sanitized.length > maxLength) {
      return const ValidationResult.invalid(
        'Nome do perfil deve ter no máximo $maxLength caracteres',
        ProfileNameError.tooLong,
      );
    }

    // 5. Verificar caracteres permitidos
    if (!_allowedPattern.hasMatch(sanitized)) {
      return const ValidationResult.invalid(
        'Nome contém caracteres não permitidos',
        ProfileNameError.invalidChars,
      );
    }

    // 6. Nome válido
    return ValidationResult.valid(sanitized);
  }

  /// Sanitiza o nome removendo caracteres problemáticos
  ///
  /// Operações:
  /// 1. Remove caracteres invisíveis (zero-width, BOM, etc.)
  /// 2. Aplica trim (remove espaços início/fim)
  /// 3. Normaliza espaços múltiplos para espaço único
  String sanitize(String input) {
    return input
        // Remover caracteres invisíveis
        .replaceAll(_invisibleChars, '')
        // Trim espaços início/fim
        .trim()
        // Normalizar espaços múltiplos
        .replaceAll(_multipleSpaces, ' ');
  }

  /// Verifica se um caractere individual é permitido
  ///
  /// Útil para validação inline durante digitação
  bool isCharAllowed(String char) {
    if (char.isEmpty) return true;
    return _allowedPattern.hasMatch(char);
  }

  /// Conta caracteres válidos (para contador visual)
  ///
  /// Conta o comprimento do nome após sanitização
  int countValidChars(String input) {
    return sanitize(input).length;
  }
}

/// Resultado da validação de nome
class ValidationResult {
  /// Se o nome é válido
  final bool isValid;

  /// Nome sanitizado (disponível apenas se válido)
  final String? sanitizedValue;

  /// Mensagem de erro (disponível apenas se inválido)
  final String? errorMessage;

  /// Tipo do erro (disponível apenas se inválido)
  final ProfileNameError? errorType;

  /// Cria um resultado válido
  const ValidationResult.valid(this.sanitizedValue)
      : isValid = true,
        errorMessage = null,
        errorType = null;

  /// Cria um resultado inválido
  const ValidationResult.invalid(this.errorMessage, this.errorType)
      : isValid = false,
        sanitizedValue = null;

  @override
  String toString() {
    if (isValid) {
      return 'ValidationResult.valid($sanitizedValue)';
    }
    return 'ValidationResult.invalid($errorType: $errorMessage)';
  }
}

/// Tipos de erro de validação de nome
enum ProfileNameError {
  /// Nome vazio ou só espaços
  empty,

  /// Nome excede 30 caracteres
  tooLong,

  /// Caracteres não permitidos (emoji, especiais)
  invalidChars,
}
