import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/onboarding/presentation/welcome_page.dart';
import 'package:arrow_finder_spike/features/onboarding/presentation/tutorial_page_view.dart';
import 'package:arrow_finder_spike/features/onboarding/presentation/onboarding_screen.dart';
import 'package:arrow_finder_spike/features/onboarding/presentation/widgets/page_indicator.dart';

void main() {
  group('WelcomePage', () {
    testWidgets('renders logo, title, tagline and button', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: WelcomePage(
            onStart: () {},
          ),
        ),
      );

      // Aguardar animações
      await tester.pumpAndSettle();

      // Verifica título
      expect(find.text('Arrow Finder'), findsOneWidget);

      // Verifica tagline
      expect(
        find.text('Encontre suas flechas\ncom a câmera do celular'),
        findsOneWidget,
      );

      // Verifica botão
      expect(find.text('Começar'), findsOneWidget);

      // Verifica que ícone de GPS (logo) está presente
      expect(find.byIcon(Icons.gps_fixed_rounded), findsOneWidget);
    });

    testWidgets('calls onStart when button is pressed', (tester) async {
      bool startCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: WelcomePage(
            onStart: () => startCalled = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Começar'));
      await tester.pump();

      expect(startCalled, isTrue);
    });
  });

  group('PageIndicator', () {
    testWidgets('renders correct number of dots', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PageIndicator(
              pageCount: 3,
              currentPage: 0,
            ),
          ),
        ),
      );

      // Deve ter 3 AnimatedContainers (dots)
      expect(find.byType(AnimatedContainer), findsNWidgets(3));
    });

    testWidgets('has correct semantics', (tester) async {
      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: PageIndicator(
              pageCount: 3,
              currentPage: 1,
            ),
          ),
        ),
      );

      expect(find.bySemanticsLabel('Página 2 de 3'), findsOneWidget);
    });
  });

  group('TutorialPageView', () {
    testWidgets('renders 3 slides', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TutorialPageView(
            onComplete: () {},
            onSkip: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Primeiro slide visível
      expect(find.text('Fotografe suas flechas'), findsOneWidget);

      // PageIndicator presente
      expect(find.byType(PageIndicator), findsOneWidget);

      // Botões presentes
      expect(find.text('Pular'), findsOneWidget);
      expect(find.text('Próximo'), findsOneWidget);
    });

    testWidgets('shows "Vamos lá" on last slide', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TutorialPageView(
            onComplete: () {},
            onSkip: () {},
            initialPage: 2, // Último slide
          ),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Vamos lá'), findsOneWidget);
      expect(find.text('Próximo'), findsNothing);
    });

    testWidgets('calls onSkip when Pular is pressed', (tester) async {
      bool skipCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: TutorialPageView(
            onComplete: () {},
            onSkip: () => skipCalled = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Pular'));
      await tester.pump();

      expect(skipCalled, isTrue);
    });

    testWidgets('calls onComplete when Vamos lá is pressed on last slide',
        (tester) async {
      bool completeCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: TutorialPageView(
            onComplete: () => completeCalled = true,
            onSkip: () {},
            initialPage: 2,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('Vamos lá'));
      await tester.pump();

      expect(completeCalled, isTrue);
    });

    testWidgets('navigates to next slide on Próximo tap', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: TutorialPageView(
            onComplete: () {},
            onSkip: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica que está no primeiro slide
      expect(find.text('Fotografe suas flechas'), findsOneWidget);

      // Tap próximo
      await tester.tap(find.text('Próximo'));
      await tester.pumpAndSettle();

      // Agora deve estar no segundo slide
      expect(find.text('O app aprende as cores'), findsOneWidget);
    });
  });

  group('OnboardingScreen', () {
    testWidgets('starts with WelcomePage', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onComplete: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      // WelcomePage deve estar visível
      expect(find.text('Arrow Finder'), findsOneWidget);
      expect(find.text('Começar'), findsOneWidget);
    });

    testWidgets('transitions to Tutorial when Começar is pressed',
        (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onComplete: () {},
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Tap Começar
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Agora deve mostrar TutorialPageView
      expect(find.text('Fotografe suas flechas'), findsOneWidget);
      expect(find.text('Pular'), findsOneWidget);
    });

    testWidgets('calls onComplete when tutorial is completed', (tester) async {
      bool completeCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: OnboardingScreen(
            onComplete: () => completeCalled = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      // Iniciar tutorial
      await tester.tap(find.text('Começar'));
      await tester.pumpAndSettle();

      // Pular tutorial
      await tester.tap(find.text('Pular'));
      await tester.pumpAndSettle();

      expect(completeCalled, isTrue);
    });
  });
}
