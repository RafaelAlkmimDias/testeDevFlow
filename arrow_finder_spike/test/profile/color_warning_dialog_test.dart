import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/domain/services/color_warning_service.dart';
import 'package:arrow_finder_spike/features/profile/presentation/widgets/color_warning_dialog.dart';

void main() {
  group('ColorWarningDialog', () {
    Widget buildTestWidget(ColorWarning warning) {
      return MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () => ColorWarningDialog.show(context, warning),
              child: const Text('Show Dialog'),
            ),
          ),
        ),
      );
    }

    Future<void> showDialog(WidgetTester tester, ColorWarning warning) async {
      await tester.pumpWidget(buildTestWidget(warning));
      await tester.tap(find.text('Show Dialog'));
      await tester.pumpAndSettle();
    }

    group('Green warning', () {
      const greenWarning = ColorWarning(
        type: ColorWarningType.problematicGreen,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons encontrados na natureza.',
      );

      testWidgets('should display correct title', (tester) async {
        await showDialog(tester, greenWarning);
        expect(find.text('Atenção'), findsOneWidget);
      });

      testWidgets('should display correct message', (tester) async {
        await showDialog(tester, greenWarning);
        expect(find.textContaining('natureza'), findsOneWidget);
      });

      testWidgets('should show info icon', (tester) async {
        await showDialog(tester, greenWarning);
        expect(find.byIcon(Icons.info_outline), findsOneWidget);
      });

      testWidgets('should show two buttons: ESCOLHER OUTRA and SIM, MANTER',
          (tester) async {
        await showDialog(tester, greenWarning);
        expect(find.text('ESCOLHER OUTRA'), findsOneWidget);
        expect(find.text('SIM, MANTER'), findsOneWidget);
      });

      testWidgets('tapping SIM, MANTER should return keep', (tester) async {
        WarningDialogResult? result;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ColorWarningDialog.show(context, greenWarning);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ));

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('SIM, MANTER'));
        await tester.pumpAndSettle();

        expect(result, equals(WarningDialogResult.keep));
      });

      testWidgets('tapping ESCOLHER OUTRA should return chooseAnother',
          (tester) async {
        WarningDialogResult? result;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result = await ColorWarningDialog.show(context, greenWarning);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ));

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('ESCOLHER OUTRA'));
        await tester.pumpAndSettle();

        expect(result, equals(WarningDialogResult.chooseAnother));
      });
    });

    group('Brown warning', () {
      const brownWarning = ColorWarning(
        type: ColorWarningType.problematicBrown,
        title: 'Atenção',
        message: 'Essa cor é parecida com tons de terra ou madeira.',
      );

      testWidgets('should display correct title', (tester) async {
        await showDialog(tester, brownWarning);
        expect(find.text('Atenção'), findsOneWidget);
      });

      testWidgets('should display correct message', (tester) async {
        await showDialog(tester, brownWarning);
        expect(find.textContaining('terra'), findsOneWidget);
      });

      testWidgets('should show two buttons', (tester) async {
        await showDialog(tester, brownWarning);
        expect(find.text('ESCOLHER OUTRA'), findsOneWidget);
        expect(find.text('SIM, MANTER'), findsOneWidget);
      });
    });

    group('Achromatic warning', () {
      const achromaticWarning = ColorWarning(
        type: ColorWarningType.achromatic,
        title: 'Cor em tons neutros',
        message: 'Cores em tons de preto, branco ou cinza.',
      );

      testWidgets('should display correct title', (tester) async {
        await showDialog(tester, achromaticWarning);
        expect(find.text('Cor em tons neutros'), findsOneWidget);
      });

      testWidgets('should show contrast icon', (tester) async {
        await showDialog(tester, achromaticWarning);
        expect(find.byIcon(Icons.contrast), findsOneWidget);
      });

      testWidgets('should show single ENTENDI button', (tester) async {
        await showDialog(tester, achromaticWarning);
        expect(find.text('ENTENDI'), findsOneWidget);
        expect(find.text('ESCOLHER OUTRA'), findsNothing);
        expect(find.text('SIM, MANTER'), findsNothing);
      });

      testWidgets('tapping ENTENDI should return keep', (tester) async {
        WarningDialogResult? result;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result =
                      await ColorWarningDialog.show(context, achromaticWarning);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ));

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('ENTENDI'));
        await tester.pumpAndSettle();

        expect(result, equals(WarningDialogResult.keep));
      });
    });

    group('Similarity warning', () {
      const similarWarning = ColorWarning(
        type: ColorWarningType.similarExists,
        title: 'Cor similar encontrada',
        message: 'Uma cor muito parecida já existe no perfil.',
      );

      testWidgets('should display correct title', (tester) async {
        await showDialog(tester, similarWarning);
        expect(find.text('Cor similar encontrada'), findsOneWidget);
      });

      testWidgets('should show compare arrows icon', (tester) async {
        await showDialog(tester, similarWarning);
        expect(find.byIcon(Icons.compare_arrows), findsOneWidget);
      });

      testWidgets('should show SUBSTITUIR ANTERIOR and MANTER AMBAS buttons',
          (tester) async {
        await showDialog(tester, similarWarning);
        expect(find.text('SUBSTITUIR ANTERIOR'), findsOneWidget);
        expect(find.text('MANTER AMBAS'), findsOneWidget);
        expect(find.text('ESCOLHER OUTRA'), findsNothing);
        expect(find.text('SIM, MANTER'), findsNothing);
      });

      testWidgets('tapping MANTER AMBAS should return keepBoth',
          (tester) async {
        WarningDialogResult? result;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result =
                      await ColorWarningDialog.show(context, similarWarning);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ));

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('MANTER AMBAS'));
        await tester.pumpAndSettle();

        expect(result, equals(WarningDialogResult.keepBoth));
      });

      testWidgets('tapping SUBSTITUIR ANTERIOR should return replace',
          (tester) async {
        WarningDialogResult? result;
        await tester.pumpWidget(MaterialApp(
          home: Scaffold(
            body: Builder(
              builder: (context) => ElevatedButton(
                onPressed: () async {
                  result =
                      await ColorWarningDialog.show(context, similarWarning);
                },
                child: const Text('Show Dialog'),
              ),
            ),
          ),
        ));

        await tester.tap(find.text('Show Dialog'));
        await tester.pumpAndSettle();

        await tester.tap(find.text('SUBSTITUIR ANTERIOR'));
        await tester.pumpAndSettle();

        expect(result, equals(WarningDialogResult.replace));
      });
    });

    group('Dialog behavior', () {
      const warning = ColorWarning(
        type: ColorWarningType.problematicGreen,
        title: 'Test',
        message: 'Test message',
      );

      testWidgets('dialog should not dismiss on barrier tap', (tester) async {
        await showDialog(tester, warning);

        // Tentar fechar tocando fora do dialog
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        // Dialog ainda deve estar visível
        expect(find.text('Test'), findsOneWidget);
      });

      testWidgets('dialog has rounded corners', (tester) async {
        await showDialog(tester, warning);

        final alertDialog = tester.widget<AlertDialog>(find.byType(AlertDialog));
        expect(alertDialog.shape, isA<RoundedRectangleBorder>());
      });
    });

    group('WarningDialogResult enum', () {
      test('keep is defined', () {
        expect(WarningDialogResult.keep, isNotNull);
      });

      test('chooseAnother is defined', () {
        expect(WarningDialogResult.chooseAnother, isNotNull);
      });

      test('keepBoth is defined', () {
        expect(WarningDialogResult.keepBoth, isNotNull);
      });

      test('replace is defined', () {
        expect(WarningDialogResult.replace, isNotNull);
      });
    });
  });
}
