import 'package:flutter/material.dart';
import 'package:flutter/semantics.dart';
import '../../../core/theme/app_theme.dart';
import 'tutorial_content.dart';
import 'tutorial_page.dart';
import 'widgets/page_indicator.dart';
import 'widgets/onboarding_button.dart';

/// Container do PageView com os 3 slides do tutorial
class TutorialPageView extends StatefulWidget {
  final VoidCallback onComplete;
  final VoidCallback onSkip;
  final int initialPage;

  const TutorialPageView({
    super.key,
    required this.onComplete,
    required this.onSkip,
    this.initialPage = 0,
  });

  @override
  State<TutorialPageView> createState() => _TutorialPageViewState();
}

class _TutorialPageViewState extends State<TutorialPageView> {
  late PageController _pageController;
  int _currentPage = 0;

  @override
  void initState() {
    super.initState();
    _currentPage = widget.initialPage;
    _pageController = PageController(initialPage: _currentPage);
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _onPageChanged(int page) {
    setState(() => _currentPage = page);

    // Anunciar para screen readers (AC7)
    // ignore: deprecated_member_use
    SemanticsService.announce(
      'Slide ${page + 1} de ${tutorialSlides.length}: ${tutorialSlides[page].title}',
      TextDirection.ltr,
    );
  }

  void _nextPage() {
    if (_currentPage < tutorialSlides.length - 1) {
      _pageController.nextPage(
        duration: const Duration(milliseconds: 300),
        curve: Curves.easeInOut,
      );
    } else {
      widget.onComplete();
    }
  }

  bool get _isLastPage => _currentPage == tutorialSlides.length - 1;

  @override
  Widget build(BuildContext context) {
    return SafeArea(
      child: Column(
        children: [
          // PageView com slides
          Expanded(
            child: PageView.builder(
              controller: _pageController,
              onPageChanged: _onPageChanged,
              physics: const BouncingScrollPhysics(),
              itemCount: tutorialSlides.length,
              itemBuilder: (context, index) {
                return TutorialPage(slide: tutorialSlides[index]);
              },
            ),
          ),

          // Indicador de página
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 16),
            child: PageIndicator(
              pageCount: tutorialSlides.length,
              currentPage: _currentPage,
            ),
          ),

          // Botões de navegação
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: OnboardingStyles.horizontalPadding,
            ),
            child: Row(
              children: [
                // Botão Pular
                Expanded(
                  child: OnboardingSecondaryButton(
                    label: 'Pular',
                    onPressed: widget.onSkip,
                  ),
                ),

                const SizedBox(width: 16),

                // Botão Próximo/Vamos lá
                Expanded(
                  flex: 2,
                  child: OnboardingPrimaryButton(
                    label: _isLastPage ? 'Vamos lá' : 'Próximo',
                    onPressed: _nextPage,
                    icon: _isLastPage
                        ? Icons.check_rounded
                        : Icons.arrow_forward_rounded,
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 32),
        ],
      ),
    );
  }
}
