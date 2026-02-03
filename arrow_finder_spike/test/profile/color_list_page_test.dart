import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/presentation/create_profile/color_list_page.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';

void main() {
  // Helper para criar cores de teste
  ProfileColor createTestColor({
    required String id,
    double h = 0,
    double s = 0.8,
    double v = 0.8,
    bool isAchromatic = false,
  }) {
    // Converter HSV para RGB aproximado
    final rgb = _hsvToRgb(h, s, v);
    return ProfileColor(
      id: id,
      r: rgb.$1,
      g: rgb.$2,
      b: rgb.$3,
      h: h,
      s: s,
      v: v,
      isAchromatic: isAchromatic,
      createdAt: DateTime.now(),
    );
  }

  // Cores de teste
  final redColor = createTestColor(id: '1', h: 0);
  final greenColor = createTestColor(id: '2', h: 120);
  final blueColor = createTestColor(id: '3', h: 240);
  final yellowColor = createTestColor(id: '4', h: 60);
  final cyanColor = createTestColor(id: '5', h: 180);

  Widget buildTestWidget({
    required List<ProfileColor> colors,
    void Function(ProfileColor)? onRemoveColor,
    VoidCallback? onAddMore,
    VoidCallback? onFinalize,
    VoidCallback? onBack,
  }) {
    return MaterialApp(
      home: ColorListPage(
        colors: colors,
        onRemoveColor: onRemoveColor ?? (_) {},
        onAddMore: onAddMore ?? () {},
        onFinalize: onFinalize ?? () {},
        onBack: onBack ?? () {},
      ),
    );
  }

  group('ColorListPage', () {
    group('Display', () {
      testWidgets('should show all colors in list', (tester) async {
        final colors = [redColor, greenColor, blueColor];

        await tester.pumpWidget(buildTestWidget(colors: colors));

        // Verificar se todas as cores aparecem
        expect(find.text('Vermelho'), findsOneWidget);
        expect(find.text('Verde'), findsOneWidget);
        expect(find.text('Azul'), findsOneWidget);

        // Verificar contador no título
        expect(find.text('Cores do Perfil (3/5)'), findsOneWidget);
      });

      testWidgets('should show empty state when no colors', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: []));

        expect(find.text('Nenhuma cor adicionada'), findsOneWidget);
        expect(find.text('Tire uma foto para extrair a primeira cor'), findsOneWidget);
        expect(find.byIcon(Icons.palette_outlined), findsOneWidget);
      });

      testWidgets('should show "Adicionar outra cor?" when < 5 colors', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: [redColor, greenColor]));

        expect(find.text('Adicionar outra cor?'), findsOneWidget);
      });

      testWidgets('should show "Limite de 5 cores atingido" when = 5 colors', (tester) async {
        final fiveColors = [redColor, greenColor, blueColor, yellowColor, cyanColor];

        await tester.pumpWidget(buildTestWidget(colors: fiveColors));

        expect(find.text('Limite de 5 cores atingido'), findsOneWidget);
        expect(find.text('Adicionar outra cor?'), findsNothing);
      });

      testWidgets('should hide "SIM, MAIS UMA" button when = 5 colors', (tester) async {
        final fiveColors = [redColor, greenColor, blueColor, yellowColor, cyanColor];

        await tester.pumpWidget(buildTestWidget(colors: fiveColors));

        expect(find.text('SIM, MAIS UMA'), findsNothing);
        expect(find.text('FINALIZAR'), findsOneWidget);
      });

      testWidgets('should show "SIM, MAIS UMA" button when < 5 colors', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: [redColor]));

        expect(find.text('SIM, MAIS UMA'), findsOneWidget);
        expect(find.text('FINALIZAR'), findsOneWidget);
      });
    });

    group('Actions', () {
      testWidgets('should call onAddMore when "SIM, MAIS UMA" tapped', (tester) async {
        var addMoreCalled = false;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onAddMore: () => addMoreCalled = true,
        ));

        await tester.tap(find.text('SIM, MAIS UMA'));
        await tester.pump();

        expect(addMoreCalled, isTrue);
      });

      testWidgets('should call onFinalize when "FINALIZAR" tapped', (tester) async {
        var finalizeCalled = false;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onFinalize: () => finalizeCalled = true,
        ));

        await tester.tap(find.text('FINALIZAR'));
        await tester.pump();

        expect(finalizeCalled, isTrue);
      });

      testWidgets('should disable "FINALIZAR" when 0 colors', (tester) async {
        var finalizeCalled = false;

        await tester.pumpWidget(buildTestWidget(
          colors: [],
          onFinalize: () => finalizeCalled = true,
        ));

        // Botão deve estar desabilitado
        final button = tester.widget<ElevatedButton>(find.widgetWithText(ElevatedButton, 'FINALIZAR'));
        expect(button.onPressed, isNull);

        // Tap não deve funcionar
        await tester.tap(find.text('FINALIZAR'));
        await tester.pump();

        expect(finalizeCalled, isFalse);
      });

      testWidgets('should call onBack when back button tapped', (tester) async {
        var backCalled = false;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onBack: () => backCalled = true,
        ));

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pump();

        expect(backCalled, isTrue);
      });
    });

    group('Swipe to Delete', () {
      testWidgets('should show delete background on swipe left', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: [redColor]));

        // Encontrar o card e fazer swipe
        final card = find.byType(Dismissible);
        expect(card, findsOneWidget);

        // Iniciar o swipe (mas não completar)
        await tester.drag(card, const Offset(-100, 0));
        await tester.pump();

        // Verificar que o background vermelho aparece
        expect(find.byIcon(Icons.delete), findsOneWidget);
      });

      testWidgets('should show confirmation dialog on swipe left', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: [redColor]));

        // Fazer swipe completo
        await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
        await tester.pumpAndSettle();

        // Verificar dialog de confirmação
        expect(find.text('Remover cor?'), findsOneWidget);
        expect(find.text('Esta cor será removida do perfil.'), findsOneWidget);
        expect(find.text('CANCELAR'), findsOneWidget);
        expect(find.text('REMOVER'), findsOneWidget);
      });

      testWidgets('should call onRemoveColor when confirm remove', (tester) async {
        ProfileColor? removedColor;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onRemoveColor: (color) => removedColor = color,
        ));

        // Fazer swipe
        await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
        await tester.pumpAndSettle();

        // Confirmar remoção
        await tester.tap(find.text('REMOVER'));
        await tester.pumpAndSettle();

        expect(removedColor, equals(redColor));
      });

      testWidgets('should not remove color when cancel', (tester) async {
        ProfileColor? removedColor;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onRemoveColor: (color) => removedColor = color,
        ));

        // Fazer swipe
        await tester.drag(find.byType(Dismissible), const Offset(-500, 0));
        await tester.pumpAndSettle();

        // Cancelar remoção
        await tester.tap(find.text('CANCELAR'));
        await tester.pumpAndSettle();

        expect(removedColor, isNull);
      });
    });

    group('Icon Button Delete', () {
      testWidgets('should show confirmation dialog when tap X icon', (tester) async {
        await tester.pumpWidget(buildTestWidget(colors: [redColor]));

        // Tap no ícone X
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Verificar dialog de confirmação
        expect(find.text('Remover cor?'), findsOneWidget);
        expect(find.text('CANCELAR'), findsOneWidget);
        expect(find.text('REMOVER'), findsOneWidget);
      });

      testWidgets('should call onRemoveColor when confirm via icon', (tester) async {
        ProfileColor? removedColor;

        await tester.pumpWidget(buildTestWidget(
          colors: [redColor],
          onRemoveColor: (color) => removedColor = color,
        ));

        // Tap no ícone X
        await tester.tap(find.byIcon(Icons.close));
        await tester.pumpAndSettle();

        // Confirmar remoção
        await tester.tap(find.text('REMOVER'));
        await tester.pumpAndSettle();

        expect(removedColor, equals(redColor));
      });
    });
  });
}

// Helper para converter HSV para RGB
(int, int, int) _hsvToRgb(double h, double s, double v) {
  final c = v * s;
  final x = c * (1 - ((h / 60) % 2 - 1).abs());
  final m = v - c;

  double r1, g1, b1;
  if (h < 60) {
    r1 = c; g1 = x; b1 = 0;
  } else if (h < 120) {
    r1 = x; g1 = c; b1 = 0;
  } else if (h < 180) {
    r1 = 0; g1 = c; b1 = x;
  } else if (h < 240) {
    r1 = 0; g1 = x; b1 = c;
  } else if (h < 300) {
    r1 = x; g1 = 0; b1 = c;
  } else {
    r1 = c; g1 = 0; b1 = x;
  }

  return (
    ((r1 + m) * 255).round().clamp(0, 255),
    ((g1 + m) * 255).round().clamp(0, 255),
    ((b1 + m) * 255).round().clamp(0, 255),
  );
}
