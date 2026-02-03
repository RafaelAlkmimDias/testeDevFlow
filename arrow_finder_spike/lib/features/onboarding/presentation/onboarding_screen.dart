import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'welcome_page.dart';
import 'tutorial_page_view.dart';

/// Tela principal do onboarding
/// Gerencia navegação entre Welcome e Tutorial
class OnboardingScreen extends StatefulWidget {
  final VoidCallback onComplete;

  const OnboardingScreen({
    super.key,
    required this.onComplete,
  });

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  bool _showTutorial = false;

  @override
  void initState() {
    super.initState();
    // Forçar portrait durante onboarding (decisão de design)
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
    ]);
  }

  @override
  void dispose() {
    // Restaurar orientações permitidas
    SystemChrome.setPreferredOrientations([
      DeviceOrientation.portraitUp,
      DeviceOrientation.portraitDown,
      DeviceOrientation.landscapeLeft,
      DeviceOrientation.landscapeRight,
    ]);
    super.dispose();
  }

  void _startTutorial() {
    setState(() {
      _showTutorial = true;
    });
  }

  void _completeTutorial() {
    widget.onComplete();
  }

  void _skipTutorial() {
    widget.onComplete();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: AnimatedSwitcher(
        duration: const Duration(milliseconds: 400),
        transitionBuilder: (child, animation) {
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: Tween<Offset>(
                begin: const Offset(0.1, 0),
                end: Offset.zero,
              ).animate(CurvedAnimation(
                parent: animation,
                curve: Curves.easeOut,
              )),
              child: child,
            ),
          );
        },
        child: _showTutorial
            ? TutorialPageView(
                key: const ValueKey('tutorial'),
                onComplete: _completeTutorial,
                onSkip: _skipTutorial,
              )
            : WelcomePage(
                key: const ValueKey('welcome'),
                onStart: _startTutorial,
              ),
      ),
    );
  }
}
