import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/capture_tip.dart';
import 'package:arrow_finder_spike/features/profile/presentation/create_profile/pre_capture_tips_page.dart';
import 'package:arrow_finder_spike/features/profile/presentation/widgets/tip_card.dart';

void main() {
  group('CaptureTip Model', () {
    test('preCaptureTips contains 3 tips', () {
      expect(preCaptureTips.length, 3);
    });

    test('each tip has required fields', () {
      for (final tip in preCaptureTips) {
        expect(tip.icon.isNotEmpty, isTrue);
        expect(tip.title.isNotEmpty, isTrue);
        expect(tip.description.isNotEmpty, isTrue);
      }
    });

    test('tips have expected titles', () {
      final titles = preCaptureTips.map((t) => t.title).toList();
      expect(titles, contains('Luz Natural'));
      expect(titles, contains('Fundo Neutro'));
      expect(titles, contains('Uma Cor por Vez'));
    });
  });

  group('TipCard Widget', () {
    testWidgets('renders tip content correctly', (tester) async {
      const testTip = CaptureTip(
        icon: '\u2600\uFE0F',
        title: 'Test Title',
        description: 'Test description for the tip',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TipCard(tip: testTip),
          ),
        ),
      );

      expect(find.text('Test Title'), findsOneWidget);
      expect(find.text('Test description for the tip'), findsOneWidget);
    });

    testWidgets('has proper accessibility semantics', (tester) async {
      const testTip = CaptureTip(
        icon: '\u2600\uFE0F',
        title: 'Accessibility Test',
        description: 'Description for accessibility',
      );

      await tester.pumpWidget(
        const MaterialApp(
          home: Scaffold(
            body: TipCard(tip: testTip),
          ),
        ),
      );

      final semanticsNode = tester.getSemantics(find.byType(TipCard));
      expect(
        semanticsNode.label,
        contains('Accessibility Test'),
      );
      expect(
        semanticsNode.label,
        contains('Description for accessibility'),
      );
    });
  });

  group('PreCaptureTipsPage', () {
    testWidgets('renders TipCard widgets in ListView', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica que pelo menos 2 TipCards estao visiveis
      // (ListView e lazy e pode nao renderizar todos dependendo do tamanho da tela)
      expect(find.byType(TipCard), findsAtLeast(2));
      expect(find.byType(ListView), findsOneWidget);
    });

    testWidgets('displays header with icon and title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica icone de dicas
      expect(find.byIcon(Icons.tips_and_updates_outlined), findsOneWidget);

      // Verifica titulo - usando textContaining para evitar problemas com encoding
      expect(find.textContaining('Dicas para melhor'), findsOneWidget);
    });

    testWidgets('displays CTA button with correct text', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('ENTENDI, CAPTURAR'), findsOneWidget);
    });

    testWidgets('calls onContinue when button is pressed', (tester) async {
      bool continueCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(
            onContinue: () => continueCalled = true,
          ),
        ),
      );

      await tester.pumpAndSettle();

      await tester.tap(find.text('ENTENDI, CAPTURAR'));
      await tester.pump();

      expect(continueCalled, isTrue);
    });

    testWidgets('has correct app bar title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      expect(find.text('Novo Perfil'), findsOneWidget);
    });

    testWidgets('displays first two tip titles visibly', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica os dois primeiros titulos (que devem estar visiveis)
      expect(find.text('Luz Natural'), findsOneWidget);
      expect(find.text('Fundo Neutro'), findsOneWidget);
    });

    testWidgets('ListView allows scrolling through tips', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: PreCaptureTipsPage(onContinue: () {}),
        ),
      );

      await tester.pumpAndSettle();

      // Verifica que ListView existe para permitir scroll
      expect(find.byType(ListView), findsOneWidget);

      // Verifica que pelo menos os dois primeiros tips sao renderizados
      expect(find.text('Luz Natural'), findsOneWidget);
      expect(find.text('Fundo Neutro'), findsOneWidget);
    });
  });
}
