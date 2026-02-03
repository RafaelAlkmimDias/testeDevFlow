import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';

/// Dados de cada slide do tutorial
class TutorialSlide {
  final String title;
  final String description;
  final IconData icon;
  final Color accentColor;
  final String semanticLabel;

  const TutorialSlide({
    required this.title,
    required this.description,
    required this.icon,
    required this.accentColor,
    required this.semanticLabel,
  });
}

/// Conteúdo dos 3 slides do tutorial
const List<TutorialSlide> tutorialSlides = [
  TutorialSlide(
    title: 'Fotografe suas flechas',
    description:
        'Posicione suas flechas mostrando as penas coloridas e tire uma foto',
    icon: Icons.camera_alt_rounded,
    accentColor: AppColors.slideCapture,
    semanticLabel: 'Ilustração de uma câmera fotografando flechas coloridas',
  ),
  TutorialSlide(
    title: 'O app aprende as cores',
    description: 'Detectamos automaticamente as cores das suas penas e nocks',
    icon: Icons.palette_rounded,
    accentColor: AppColors.slideDetection,
    semanticLabel: 'Ilustração de paleta de cores sendo extraídas de uma foto',
  ),
  TutorialSlide(
    title: 'Encontre flechas perdidas',
    description:
        'Aponte a câmera para o campo e veja as cores destacadas em tempo real',
    icon: Icons.search_rounded,
    accentColor: AppColors.slideSearch,
    semanticLabel:
        'Ilustração de tela com overlay destacando flechas no campo',
  ),
];
