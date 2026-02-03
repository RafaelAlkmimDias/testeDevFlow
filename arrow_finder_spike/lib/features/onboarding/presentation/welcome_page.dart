import 'dart:math' as math;
import 'package:flutter/material.dart';
import '../../../core/theme/app_colors.dart';
import '../../../core/theme/app_theme.dart';
import 'widgets/onboarding_button.dart';

/// Página inicial de boas-vindas do onboarding
class WelcomePage extends StatefulWidget {
  final VoidCallback onStart;

  const WelcomePage({
    super.key,
    required this.onStart,
  });

  @override
  State<WelcomePage> createState() => _WelcomePageState();
}

class _WelcomePageState extends State<WelcomePage>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _logoFadeAnimation;
  late Animation<double> _logoScaleAnimation;
  late Animation<double> _titleFadeAnimation;
  late Animation<double> _taglineFadeAnimation;
  late Animation<double> _buttonFadeAnimation;
  late Animation<Offset> _buttonSlideAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 1200),
      vsync: this,
    );

    // Logo: FadeIn + ScaleUp (0-300ms)
    _logoFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOut),
      ),
    );
    _logoScaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.25, curve: Curves.easeOutBack),
      ),
    );

    // Título: FadeIn (200-500ms)
    _titleFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.17, 0.42, curve: Curves.easeOut),
      ),
    );

    // Tagline: FadeIn (400-700ms)
    _taglineFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.33, 0.58, curve: Curves.easeOut),
      ),
    );

    // Botão: FadeIn + SlideUp (600-1000ms)
    _buttonFadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.83, curve: Curves.easeOut),
      ),
    );
    _buttonSlideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.5), end: Offset.zero).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.5, 0.83, curve: Curves.easeOut),
      ),
    );

    _controller.forward();
  }

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final textScaler = MediaQuery.textScalerOf(context);
    final limitedScale = math.min(textScaler.scale(1.0), 1.3);
    final theme = Theme.of(context);

    return Semantics(
      label: 'Tela de boas-vindas do Arrow Finder',
      child: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(
            horizontal: OnboardingStyles.horizontalPadding,
          ),
          child: Column(
            children: [
              const Spacer(flex: 2),

              // Logo
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return Transform.scale(
                    scale: _logoScaleAnimation.value,
                    child: Opacity(
                      opacity: _logoFadeAnimation.value,
                      child: child,
                    ),
                  );
                },
                child: Semantics(
                  image: true,
                  label: 'Logo do Arrow Finder, aplicativo para encontrar flechas',
                  child: Container(
                    width: 120,
                    height: 120,
                    decoration: BoxDecoration(
                      shape: BoxShape.circle,
                      gradient: LinearGradient(
                        begin: Alignment.topLeft,
                        end: Alignment.bottomRight,
                        colors: [
                          AppColors.primary,
                          AppColors.primaryDark,
                        ],
                      ),
                      boxShadow: [
                        BoxShadow(
                          color: AppColors.primary.withValues(alpha: 0.4),
                          blurRadius: 24,
                          offset: const Offset(0, 8),
                        ),
                      ],
                    ),
                    child: const Icon(
                      Icons.gps_fixed_rounded,
                      size: 64,
                      color: Colors.white,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Título
              AnimatedBuilder(
                animation: _titleFadeAnimation,
                builder: (context, child) {
                  return Opacity(
                    opacity: _titleFadeAnimation.value,
                    child: child,
                  );
                },
                child: Semantics(
                  header: true,
                  child: Text(
                    'Arrow Finder',
                    style: OnboardingStyles.titleStyle.copyWith(
                      fontSize: 32 * limitedScale,
                      color: theme.colorScheme.onSurface,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ),
              ),

              const SizedBox(height: 16),

              // Tagline
              AnimatedBuilder(
                animation: _taglineFadeAnimation,
                builder: (context, child) {
                  return Opacity(
                    opacity: _taglineFadeAnimation.value,
                    child: child,
                  );
                },
                child: Text(
                  'Encontre suas flechas\ncom a câmera do celular',
                  style: OnboardingStyles.descriptionStyle.copyWith(
                    fontSize: 18 * limitedScale,
                    color: theme.colorScheme.onSurface.withValues(alpha: 0.7),
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const Spacer(flex: 3),

              // Botão Começar
              AnimatedBuilder(
                animation: _controller,
                builder: (context, child) {
                  return SlideTransition(
                    position: _buttonSlideAnimation,
                    child: Opacity(
                      opacity: _buttonFadeAnimation.value,
                      child: child,
                    ),
                  );
                },
                child: Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  child: Semantics(
                    button: true,
                    label: 'Começar tutorial do aplicativo',
                    child: OnboardingPrimaryButton(
                      label: 'Começar',
                      onPressed: widget.onStart,
                      icon: Icons.arrow_forward_rounded,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 48),
            ],
          ),
        ),
      ),
    );
  }
}
