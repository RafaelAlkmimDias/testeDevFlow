import 'package:flutter/material.dart';

/// Ilustração animada para slides do tutorial
class SlideIllustration extends StatelessWidget {
  final IconData icon;
  final Color accentColor;
  final String semanticLabel;

  const SlideIllustration({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.semanticLabel,
  });

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;

    return Semantics(
      image: true,
      label: semanticLabel,
      child: Container(
        width: double.infinity,
        padding: const EdgeInsets.all(32),
        child: AspectRatio(
          aspectRatio: 1,
          child: Container(
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              gradient: RadialGradient(
                colors: [
                  accentColor.withValues(alpha: 0.2),
                  accentColor.withValues(alpha: 0.05),
                ],
              ),
            ),
            child: Center(
              child: Container(
                padding: const EdgeInsets.all(24),
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: accentColor.withValues(alpha: isDark ? 0.3 : 0.15),
                ),
                child: Icon(
                  icon,
                  size: 80,
                  color: accentColor,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Ilustração com animação de entrada
class AnimatedSlideIllustration extends StatefulWidget {
  final IconData icon;
  final Color accentColor;
  final String semanticLabel;

  const AnimatedSlideIllustration({
    super.key,
    required this.icon,
    required this.accentColor,
    required this.semanticLabel,
  });

  @override
  State<AnimatedSlideIllustration> createState() =>
      _AnimatedSlideIllustrationState();
}

class _AnimatedSlideIllustrationState extends State<AnimatedSlideIllustration>
    with SingleTickerProviderStateMixin {
  late AnimationController _controller;
  late Animation<double> _scaleAnimation;
  late Animation<double> _fadeAnimation;

  @override
  void initState() {
    super.initState();
    _controller = AnimationController(
      duration: const Duration(milliseconds: 600),
      vsync: this,
    );

    _scaleAnimation = Tween<double>(begin: 0.8, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: Curves.easeOutBack,
      ),
    );

    _fadeAnimation = Tween<double>(begin: 0.0, end: 1.0).animate(
      CurvedAnimation(
        parent: _controller,
        curve: const Interval(0.0, 0.6, curve: Curves.easeOut),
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
    return AnimatedBuilder(
      animation: _controller,
      builder: (context, child) {
        return Transform.scale(
          scale: _scaleAnimation.value,
          child: Opacity(
            opacity: _fadeAnimation.value,
            child: SlideIllustration(
              icon: widget.icon,
              accentColor: widget.accentColor,
              semanticLabel: widget.semanticLabel,
            ),
          ),
        );
      },
    );
  }
}
