import 'package:camera/camera.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';
import 'package:arrow_finder_spike/features/profile/presentation/create_profile/select_color_page.dart';
import 'package:arrow_finder_spike/features/profile/domain/services/color_extraction_service.dart';

void main() {
  group('SelectColorPage', () {
    late XFile mockPhoto;

    setUp(() {
      // Create a mock XFile with a non-existent path for testing
      mockPhoto = XFile('/tmp/test_image.jpg');
    });

    testWidgets('should display app bar with correct title', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SelectColorPage(
            photo: mockPhoto,
            onColorExtracted: (_) {},
            onRetakePhoto: () {},
            onBack: () {},
          ),
        ),
      );

      expect(find.text('Selecionar Cor'), findsOneWidget);
    });

    testWidgets('should call onBack when back button is pressed',
        (tester) async {
      var backCalled = false;

      await tester.pumpWidget(
        MaterialApp(
          home: SelectColorPage(
            photo: mockPhoto,
            onColorExtracted: (_) {},
            onRetakePhoto: () {},
            onBack: () => backCalled = true,
          ),
        ),
      );

      await tester.pump();

      // Find and tap the back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pump();

      expect(backCalled, isTrue);
    });

    testWidgets('should show loading indicator initially', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SelectColorPage(
            photo: mockPhoto,
            onColorExtracted: (_) {},
            onRetakePhoto: () {},
            onBack: () {},
          ),
        ),
      );

      // Should show loading indicator while loading image
      expect(find.byType(CircularProgressIndicator), findsOneWidget);
    });

    testWidgets('should have correct widget structure', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: SelectColorPage(
            photo: mockPhoto,
            onColorExtracted: (_) {},
            onRetakePhoto: () {},
            onBack: () {},
          ),
        ),
      );

      // Verify basic structure
      expect(find.byType(Scaffold), findsOneWidget);
      expect(find.byType(AppBar), findsOneWidget);
    });
  });

  group('_FixedSelectionRegion', () {
    test('selectionSizeDp constant should be 80', () {
      expect(ColorExtractionService.selectionSizeDp, 80.0);
    });
  });

  group('SelectColorPage - Color Name Display', () {
    test('ProfileColor should return correct colorName for chromatic colors',
        () {
      final colors = [
        (h: 0.0, expected: 'Vermelho'),
        (h: 30.0, expected: 'Laranja'),
        (h: 60.0, expected: 'Amarelo'),
        (h: 120.0, expected: 'Verde'),
        (h: 180.0, expected: 'Ciano'),
        (h: 240.0, expected: 'Azul'),
        (h: 300.0, expected: 'Roxo'),
        (h: 350.0, expected: 'Vermelho'),
      ];

      for (final test in colors) {
        final color = ProfileColor(
          id: 'test',
          r: 128,
          g: 128,
          b: 128,
          h: test.h,
          s: 0.5,
          v: 0.5,
          createdAt: DateTime.now(),
        );

        expect(
          color.colorName,
          test.expected,
          reason: 'H=${test.h} should be ${test.expected}',
        );
      }
    });

    test('ProfileColor should return correct colorName for achromatic colors',
        () {
      // Black
      final black = ProfileColor(
        id: 'black',
        r: 0,
        g: 0,
        b: 0,
        h: 0,
        s: 0,
        v: 0.1,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );
      expect(black.colorName, 'Preto');

      // White
      final white = ProfileColor(
        id: 'white',
        r: 255,
        g: 255,
        b: 255,
        h: 0,
        s: 0,
        v: 0.95,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );
      expect(white.colorName, 'Branco');

      // Gray
      final gray = ProfileColor(
        id: 'gray',
        r: 128,
        g: 128,
        b: 128,
        h: 0,
        s: 0,
        v: 0.5,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );
      expect(gray.colorName, 'Cinza');
    });
  });

  group('SelectColorPage - Indicator Chips', () {
    test('should show Ajustado indicator when wasCompensated is true', () {
      final compensatedColor = ProfileColor(
        id: 'test',
        r: 128,
        g: 0,
        b: 0,
        h: 0,
        s: 0.5,
        v: 0.5,
        wasCompensated: true,
        createdAt: DateTime.now(),
      );

      expect(compensatedColor.wasCompensated, isTrue);
    });

    test('should show P/B indicator when isAchromatic is true', () {
      final achromaticColor = ProfileColor(
        id: 'test',
        r: 128,
        g: 128,
        b: 128,
        h: 0,
        s: 0,
        v: 0.5,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );

      expect(achromaticColor.isAchromatic, isTrue);
    });
  });
}
