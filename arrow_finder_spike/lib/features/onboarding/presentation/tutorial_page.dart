import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_theme.dart';
import 'tutorial_content.dart';
import 'widgets/slide_illustration.dart';

/// Slide individual do tutorial
class TutorialPage extends StatelessWidget {
  final TutorialSlide slide;

  const TutorialPage({
    super.key,
    required this.slide,
  });

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    // Limitar escala para não quebrar layout (AC8)
    final limitedScale = math.min(textScaler.scale(1.0), 1.3);

    return LayoutBuilder(
      builder: (context, constraints) {
        final isCompact = constraints.maxHeight < 500;

        return Semantics(
          label: '${slide.title}. ${slide.description}',
          child: Column(
            children: [
              // Ilustração
              Expanded(
                flex: isCompact ? 2 : 3,
                child: AnimatedSlideIllustration(
                  icon: slide.icon,
                  accentColor: slide.accentColor,
                  semanticLabel: slide.semanticLabel,
                ),
              ),

              // Conteúdo texto
              Expanded(
                flex: isCompact ? 3 : 2,
                child: SingleChildScrollView(
                  padding: EdgeInsets.symmetric(
                    horizontal: OnboardingStyles.horizontalPadding,
                    vertical: isCompact ? 8 : 16,
                  ),
                  child: Column(
                    children: [
                      Semantics(
                        header: true,
                        child: Text(
                          slide.title,
                          style: OnboardingStyles.titleStyle.copyWith(
                            fontSize: 28 * limitedScale,
                            color: Theme.of(context).colorScheme.onSurface,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ),
                      SizedBox(height: isCompact ? 8 : 16),
                      Text(
                        slide.description,
                        style: OnboardingStyles.descriptionStyle.copyWith(
                          fontSize: 16 * limitedScale,
                          color: Theme.of(context)
                              .colorScheme
                              .onSurface
                              .withValues(alpha: 0.7),
                        ),
                        textAlign: TextAlign.center,
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        );
      },
    );
  }
}
