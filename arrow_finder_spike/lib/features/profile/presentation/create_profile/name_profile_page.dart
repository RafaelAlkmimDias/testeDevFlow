import 'package:flutter/material.dart';
import 'package:uuid/uuid.dart';

import '../../data/profile_repository.dart';
import '../../domain/models/profile_color.dart';
import '../../domain/services/profile_name_validator.dart';

/// Tela de nomear perfil com validação em tempo real (AC12-AC14)
///
/// Exibe:
/// - Preview das cores do perfil
/// - Campo de nome com validação inline
/// - Contador de caracteres "X/30" (vermelho se X > 30)
/// - Botão "Salvar Perfil" (desabilitado se inválido)
///
/// Regras de validação (ADR-004 D19):
/// - 1-30 caracteres
/// - Permitido: letras, acentos, números, espaço, hífen, #
/// - Não permitido: emoji, caracteres especiais
///
/// Regras de salvamento (ADR-004 D20-D25):
/// - UUID v4 para ID
/// - Primeiro perfil = default automaticamente
/// - SnackBar para erro, manter na tela
/// - CircularProgressIndicator no botão durante save
/// - Desabilitar botão durante save
class NameProfilePage extends StatefulWidget {
  final List<ProfileColor> colors;
  final ProfileRepository repository;
  final VoidCallback onBack;
  final void Function(ColorProfile profile) onSaveSuccess;

  const NameProfilePage({
    super.key,
    required this.colors,
    required this.repository,
    required this.onBack,
    required this.onSaveSuccess,
  });

  @override
  State<NameProfilePage> createState() => _NameProfilePageState();
}

class _NameProfilePageState extends State<NameProfilePage> {
  final _nameController = TextEditingController();
  final _formKey = GlobalKey<FormState>();
  final _validator = ProfileNameValidator();
  final _uuid = const Uuid();

  bool _isSaving = false;
  String? _inlineError;
  int _charCount = 0;

  @override
  void initState() {
    super.initState();
    _nameController.addListener(_onTextChanged);
  }

  /// Atualiza validação inline em tempo real
  void _onTextChanged() {
    final text = _nameController.text;
    final count = _validator.countValidChars(text);

    setState(() {
      _charCount = count;
      // Validação inline apenas se há texto
      if (text.isNotEmpty) {
        final result = _validator.validate(text);
        _inlineError = result.isValid ? null : result.errorMessage;
      } else {
        _inlineError = null;
      }
    });
  }

  /// Validação no submit
  String? _validateOnSubmit(String? value) {
    final result = _validator.validate(value);
    return result.isValid ? null : result.errorMessage;
  }

  /// Verifica se tem cores mínimas (AC15)
  bool get _hasMinColors => widget.colors.isNotEmpty;

  /// Verifica se pode salvar
  bool get _canSave {
    final hasText = _nameController.text.isNotEmpty;
    final isOverLimit = _charCount > ProfileNameValidator.maxLength;
    final hasError = _inlineError != null || isOverLimit;
    return !_isSaving && hasText && !hasError && _hasMinColors;
  }

  /// Salva o perfil com persistência (AC14)
  Future<void> _save() async {
    // Verificar cores mínimas (AC15)
    if (!_hasMinColors) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Adicione pelo menos uma cor ao perfil'),
          ),
        );
      }
      return;
    }

    // Sanitizar antes de validar
    final sanitized = _validator.sanitize(_nameController.text);
    _nameController.text = sanitized;
    _nameController.selection = TextSelection.fromPosition(
      TextPosition(offset: sanitized.length),
    );

    if (!_formKey.currentState!.validate()) return;

    // Desabilitar botão e mostrar loading (D21, D22)
    setState(() => _isSaving = true);

    try {
      // Verificar se é primeiro perfil (D25)
      final isFirst = await widget.repository.isFirstProfile();

      // Gerar ID único com UUID v4 (D24)
      final profileId = _uuid.v4();

      // Criar perfil
      final profile = ColorProfile(
        id: profileId,
        name: sanitized,
        colors: List.from(widget.colors),
        createdAt: DateTime.now(),
        isDefault: isFirst, // Primeiro perfil é default (D25)
      );

      // Salvar perfil via repository
      await widget.repository.saveProfile(profile);

      // Sucesso - notificar callback
      if (mounted) {
        widget.onSaveSuccess(profile);
      }
    } on ProfileSaveException catch (e) {
      // Erro de persistência - mostrar SnackBar (D20)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Erro ao salvar. Tente novamente. (${e.message})'),
            action: SnackBarAction(
              label: 'TENTAR',
              onPressed: _save,
            ),
          ),
        );
        // Re-habilitar botão (D22)
        setState(() => _isSaving = false);
      }
    } catch (e) {
      // Erro genérico
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(
            content: Text('Erro ao salvar. Tente novamente.'),
          ),
        );
        setState(() => _isSaving = false);
      }
    }
  }

  @override
  void dispose() {
    _nameController.removeListener(_onTextChanged);
    _nameController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isOverLimit = _charCount > ProfileNameValidator.maxLength;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Nomear Perfil'),
        leading: IconButton(
          icon: const Icon(Icons.arrow_back),
          onPressed: _isSaving ? null : widget.onBack,
        ),
      ),
      body: Form(
        key: _formKey,
        child: Column(
          children: [
            Expanded(
              child: SingleChildScrollView(
                padding: const EdgeInsets.all(16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    // Preview das cores
                    _buildColorPreview(),

                    const SizedBox(height: 32),

                    // Campo de nome com validação inline
                    TextFormField(
                      controller: _nameController,
                      enabled: !_isSaving,
                      decoration: InputDecoration(
                        labelText: 'Nome do Perfil',
                        hintText: 'Ex: Minhas Easton Carbon',
                        helperText:
                            'Letras, números, espaço, hífen e # permitidos',
                        errorText: _inlineError,
                        border: const OutlineInputBorder(),
                        prefixIcon: const Icon(Icons.label_outline),
                        // Contador customizado
                        suffix: _buildCharCounter(isOverLimit),
                      ),
                      textCapitalization: TextCapitalization.words,
                      validator: _validateOnSubmit,
                      onFieldSubmitted: (_) => _canSave ? _save() : null,
                    ),

                    const SizedBox(height: 8),

                    // Dica sobre caracteres
                    Text(
                      'Emoji e caracteres especiais (exceto # e -) não são permitidos',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                            color: Theme.of(context).colorScheme.outline,
                          ),
                    ),

                    // Aviso se não tem cores (AC15)
                    if (!_hasMinColors) ...[
                      const SizedBox(height: 16),
                      Container(
                        padding: const EdgeInsets.all(12),
                        decoration: BoxDecoration(
                          color: Theme.of(context)
                              .colorScheme
                              .errorContainer
                              .withOpacity(0.5),
                          borderRadius: BorderRadius.circular(8),
                        ),
                        child: Row(
                          children: [
                            Icon(
                              Icons.warning_amber_rounded,
                              color: Theme.of(context).colorScheme.error,
                            ),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                'Adicione pelo menos uma cor ao perfil',
                                style: TextStyle(
                                  color: Theme.of(context).colorScheme.error,
                                ),
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            // Botão de salvar
            SafeArea(
              child: Padding(
                padding: const EdgeInsets.all(16),
                child: ElevatedButton.icon(
                  onPressed: _canSave ? _save : null,
                  icon: _isSaving
                      ? const SizedBox(
                          width: 20,
                          height: 20,
                          child: CircularProgressIndicator(
                            strokeWidth: 2,
                            color: Colors.white,
                          ),
                        )
                      : const Icon(Icons.save),
                  label: Text(_isSaving ? 'SALVANDO...' : 'SALVAR PERFIL'),
                  style: ElevatedButton.styleFrom(
                    minimumSize: const Size.fromHeight(56),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// Contador de caracteres "X/30"
  Widget _buildCharCounter(bool isOverLimit) {
    return Text(
      '$_charCount/${ProfileNameValidator.maxLength}',
      style: TextStyle(
        color: isOverLimit
            ? Theme.of(context).colorScheme.error
            : Theme.of(context).colorScheme.outline,
        fontWeight: isOverLimit ? FontWeight.bold : FontWeight.normal,
        fontSize: 12,
      ),
    );
  }

  /// Preview das cores do perfil
  Widget _buildColorPreview() {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Cores do Perfil',
              style: Theme.of(context).textTheme.titleMedium,
            ),
            const SizedBox(height: 12),
            if (widget.colors.isEmpty)
              Container(
                padding: const EdgeInsets.symmetric(vertical: 24),
                alignment: Alignment.center,
                child: Text(
                  'Nenhuma cor adicionada',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: Theme.of(context).colorScheme.outline,
                      ),
                ),
              )
            else
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: widget.colors.map((color) {
                  return Container(
                    width: 56,
                    height: 56,
                    decoration: BoxDecoration(
                      color: color.toColor(),
                      borderRadius: BorderRadius.circular(12),
                      border: Border.all(color: Colors.black12),
                      boxShadow: [
                        BoxShadow(
                          color: color.toColor().withOpacity(0.3),
                          blurRadius: 8,
                          offset: const Offset(0, 2),
                        ),
                      ],
                    ),
                  );
                }).toList(),
              ),
            const SizedBox(height: 8),
            Text(
              widget.colors.isEmpty
                  ? '0 cores'
                  : '${widget.colors.length} ${widget.colors.length == 1 ? 'cor' : 'cores'}',
              style: Theme.of(context).textTheme.bodySmall?.copyWith(
                    color: Theme.of(context).colorScheme.outline,
                  ),
            ),
          ],
        ),
      ),
    );
  }
}
