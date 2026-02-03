import 'package:flutter/material.dart';
import 'package:camera/camera.dart';

import '../../data/profile_repository.dart';
import '../../domain/models/profile_color.dart';
import '../../domain/services/color_warning_service.dart';
import '../widgets/color_warning_dialog.dart';
import 'pre_capture_tips_page.dart';
import 'capture_photo_page.dart';
import 'select_color_page.dart';
import 'color_list_page.dart';
import 'name_profile_page.dart';

/// Estados do fluxo de criação de perfil
enum CreateProfileStep {
  tips, // AC1: Orientações
  capture, // AC2-3: Câmera
  select, // AC4-6: Selecionar cor com zoom/pan
  colors, // AC10-11: Lista de cores (Phase 3)
  name, // AC12-14: Nomear e salvar (Phase 4)
}

/// Orquestrador do fluxo de criacao de perfil (US-002)
///
/// Recebe um [ProfileRepository] para persistência de perfis (AC14).
class CreateProfileScreen extends StatefulWidget {
  final ProfileRepository repository;

  const CreateProfileScreen({
    super.key,
    required this.repository,
  });

  @override
  State<CreateProfileScreen> createState() => _CreateProfileScreenState();
}

class _CreateProfileScreenState extends State<CreateProfileScreen> {
  CreateProfileStep _currentStep = CreateProfileStep.tips;
  XFile? _capturedPhoto;
  final List<ProfileColor> _colors = [];
  final ColorWarningService _warningService = ColorWarningService();

  void _goToCapture() {
    setState(() => _currentStep = CreateProfileStep.capture);
  }

  void _goBackToTips() {
    setState(() => _currentStep = CreateProfileStep.tips);
  }

  void _goBackToColors() {
    setState(() => _currentStep = CreateProfileStep.colors);
  }

  void _onPhotoCaptured(XFile photo) {
    _capturedPhoto = photo;
    // Avançar para tela de seleção de cor (AC3-AC6)
    setState(() => _currentStep = CreateProfileStep.select);
  }

  void _onRetakePhoto() {
    // Voltar para câmera para tirar outra foto
    setState(() => _currentStep = CreateProfileStep.capture);
  }

  /// Processa a cor extraída, mostrando avisos se necessário
  ///
  /// Avisos são processados sequencialmente em ordem de prioridade:
  /// 1. similarExists - Prevenção de duplicatas
  /// 2. problematicGreen - Verde/grama
  /// 3. problematicBrown - Marrom/terra
  /// 4. achromatic - Informativo
  ///
  /// Se usuário escolher "Escolher outra" em qualquer aviso,
  /// aborta a sequência e volta para seleção.
  Future<void> _onColorExtracted(ProfileColor color) async {
    // 1. Verificar avisos para esta cor
    final warnings = _warningService.checkWarnings(color, _colors);

    // 2. Processar avisos sequencialmente
    for (final warning in warnings) {
      if (!mounted) return;

      final result = await ColorWarningDialog.show(context, warning);

      switch (result) {
        case WarningDialogResult.chooseAnother:
          // Usuário quer escolher outra cor - abortar e voltar para seleção
          return;

        case WarningDialogResult.replace:
          // Remover cor similar e continuar
          _colors.removeWhere((c) => color.isSimilarTo(c));
          break;

        case WarningDialogResult.keep:
        case WarningDialogResult.keepBoth:
        case null:
          // Continuar para próximo aviso ou adicionar cor
          break;
      }
    }

    // 3. Todos os avisos processados - adicionar cor
    _colors.add(color);

    // 4. Navegar baseado no número de cores
    if (_colors.length >= ColorProfile.maxColors) {
      // Atingiu limite - mostrar feedback e ir para nomear perfil (D18)
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('Limite de ${ColorProfile.maxColors} cores atingido'),
            duration: const Duration(milliseconds: 1500),
          ),
        );
        // Pequeno delay para feedback visual
        await Future.delayed(const Duration(milliseconds: 800));
      }
      if (mounted) {
        setState(() => _currentStep = CreateProfileStep.name);
      }
    } else {
      // Ainda pode adicionar mais - ir para lista de cores
      setState(() => _currentStep = CreateProfileStep.colors);
    }
  }

  Future<bool> _onWillPop() async {
    // Navegação back baseada no estado atual
    switch (_currentStep) {
      case CreateProfileStep.capture:
        if (_colors.isEmpty) {
          _goBackToTips();
        } else {
          _goBackToColors();
        }
        return false;

      case CreateProfileStep.select:
        setState(() => _currentStep = CreateProfileStep.capture);
        return false;

      case CreateProfileStep.colors:
        // Se tiver cores, confirmar descarte
        if (_colors.isNotEmpty) {
          return await _showDiscardConfirmation();
        }
        _goBackToTips();
        return false;

      case CreateProfileStep.name:
        setState(() => _currentStep = CreateProfileStep.colors);
        return false;

      case CreateProfileStep.tips:
        return true;
    }
  }

  /// Callback quando o perfil é salvo com sucesso (AC14)
  void _onSaveSuccess(ColorProfile profile) {
    // Mostrar toast de sucesso
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text('Perfil criado com sucesso!'),
          behavior: SnackBarBehavior.floating,
        ),
      );
      // Retornar o perfil criado para a tela anterior (D23)
      Navigator.of(context).pop(profile);
    }
  }

  Future<bool> _showDiscardConfirmation() async {
    final result = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Descartar perfil?'),
        content: Text(
          _colors.isNotEmpty
              ? 'Você tem ${_colors.length} ${_colors.length == 1 ? 'cor adicionada' : 'cores adicionadas'} que ${_colors.length == 1 ? 'será perdida' : 'serão perdidas'}.'
              : 'Você tem dados que serão perdidos se sair agora.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('CANCELAR'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('DESCARTAR'),
          ),
        ],
      ),
    );
    return result ?? false;
  }

  @override
  Widget build(BuildContext context) {
    return PopScope(
      canPop: _currentStep == CreateProfileStep.tips && _colors.isEmpty,
      onPopInvokedWithResult: (didPop, result) async {
        if (!didPop) {
          final shouldPop = await _onWillPop();
          if (shouldPop && context.mounted) {
            Navigator.of(context).pop();
          }
        }
      },
      child: switch (_currentStep) {
        CreateProfileStep.tips => PreCaptureTipsPage(
            onContinue: _goToCapture,
          ),
        CreateProfileStep.capture => CapturePhotoPage(
            onPhotoCaptured: _onPhotoCaptured,
            onBack: _colors.isEmpty ? _goBackToTips : _goBackToColors,
          ),
        CreateProfileStep.select => SelectColorPage(
            photo: _capturedPhoto!,
            onColorExtracted: _onColorExtracted,
            onRetakePhoto: _onRetakePhoto,
            onBack: () => setState(() => _currentStep = CreateProfileStep.capture),
          ),
        // Phase 3: Lista de cores (AC10-AC11)
        CreateProfileStep.colors => ColorListPage(
            colors: _colors,
            onRemoveColor: (color) => setState(() => _colors.remove(color)),
            onAddMore: _goToCapture,
            onFinalize: () => setState(() => _currentStep = CreateProfileStep.name),
            onBack: () async {
              if (_colors.isNotEmpty) {
                final shouldPop = await _showDiscardConfirmation();
                if (shouldPop && mounted) {
                  Navigator.of(context).pop();
                }
              } else {
                _goBackToTips();
              }
            },
          ),
        // Phase 4-5: Nomear e salvar perfil (AC12-AC15)
        CreateProfileStep.name => NameProfilePage(
            colors: _colors,
            repository: widget.repository,
            onBack: _goBackToColors,
            onSaveSuccess: _onSaveSuccess,
          ),
      },
    );
  }

}
