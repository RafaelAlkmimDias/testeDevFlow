import 'package:flutter/material.dart';
import '../core/theme/app_theme.dart';
import '../features/onboarding/presentation/onboarding_screen.dart';

/// Widget principal do aplicativo Arrow Finder
class ArrowFinderApp extends StatefulWidget {
  final bool showOnboarding;
  final VoidCallback onOnboardingComplete;
  final Widget homeScreen;

  const ArrowFinderApp({
    super.key,
    required this.showOnboarding,
    required this.onOnboardingComplete,
    required this.homeScreen,
  });

  @override
  State<ArrowFinderApp> createState() => _ArrowFinderAppState();
}

class _ArrowFinderAppState extends State<ArrowFinderApp> {
  late bool _showOnboarding;

  @override
  void initState() {
    super.initState();
    _showOnboarding = widget.showOnboarding;
  }

  void _completeOnboarding() {
    widget.onOnboardingComplete();
    setState(() {
      _showOnboarding = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Arrow Finder',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.light(),
      darkTheme: AppTheme.dark(),
      themeMode: ThemeMode.system,
      home: _showOnboarding
          ? OnboardingScreen(onComplete: _completeOnboarding)
          : widget.homeScreen,
    );
  }
}
