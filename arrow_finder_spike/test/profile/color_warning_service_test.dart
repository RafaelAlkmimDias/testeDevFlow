import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';
import 'package:arrow_finder_spike/features/profile/domain/services/color_warning_service.dart';

void main() {
  late ColorWarningService service;

  setUp(() {
    service = ColorWarningService();
  });

  /// Helper para criar uma cor com valores HSV específicos
  ProfileColor createColor({
    double h = 0,
    double s = 0.5,
    double v = 0.5,
    bool isAchromatic = false,
  }) {
    return ProfileColor(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      r: 128,
      g: 128,
      b: 128,
      h: h,
      s: s,
      v: v,
      isAchromatic: isAchromatic,
      createdAt: DateTime.now(),
    );
  }

  group('ColorWarningService', () {
    group('Green detection (H: 60-150, S: >30%, V: 20-80%)', () {
      test('H=60 (lower boundary) should trigger green warning', () {
        final color = createColor(h: 60, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('H=150 (upper boundary) should trigger green warning', () {
        final color = createColor(h: 150, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('H=59 (below lower boundary) should NOT trigger green warning', () {
        final color = createColor(h: 59, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });

      test('H=151 (above upper boundary) should NOT trigger green warning',
          () {
        final color = createColor(h: 151, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });

      test('S=30% (lower boundary) should trigger green warning', () {
        final color = createColor(h: 100, s: 0.30, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('S=29% (below lower boundary) should NOT trigger green warning', () {
        final color = createColor(h: 100, s: 0.29, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });

      test('V=20% (lower boundary) should trigger green warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.20);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('V=19% (below lower boundary) should NOT trigger green warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.19);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });

      test('V=80% (upper boundary) should trigger green warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.80);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('V=81% (above upper boundary) should NOT trigger green warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.81);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });

      test('typical grass green (H=120, S=60%, V=50%) should trigger', () {
        final color = createColor(h: 120, s: 0.60, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('achromatic color should NOT trigger green warning even in H range',
          () {
        final color = createColor(h: 100, s: 0.50, v: 0.50, isAchromatic: true);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
      });
    });

    group('Brown detection (H: 15-40, S: 30-70%, V: 20-60%)', () {
      test('H=15 (lower boundary) should trigger brown warning', () {
        final color = createColor(h: 15, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isTrue);
      });

      test('H=40 (upper boundary) should trigger brown warning', () {
        final color = createColor(h: 40, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isTrue);
      });

      test('H=14 (below lower boundary) should NOT trigger brown warning', () {
        final color = createColor(h: 14, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isFalse);
      });

      test('H=41 (above upper boundary) should NOT trigger brown warning', () {
        final color = createColor(h: 41, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isFalse);
      });

      test('typical brown (H=25, S=50%, V=40%) should trigger', () {
        final color = createColor(h: 25, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isTrue);
      });

      test('S=70% (upper boundary) should trigger brown warning', () {
        final color = createColor(h: 25, s: 0.70, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isTrue);
      });

      test('S=71% (above upper boundary) should NOT trigger brown warning', () {
        final color = createColor(h: 25, s: 0.71, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isFalse);
      });

      test('V=60% (upper boundary) should trigger brown warning', () {
        final color = createColor(h: 25, s: 0.50, v: 0.60);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isTrue);
      });

      test('V=61% (above upper boundary) should NOT trigger brown warning', () {
        final color = createColor(h: 25, s: 0.50, v: 0.61);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isFalse);
      });
    });

    group('Achromatic detection', () {
      test('achromatic color should trigger achromatic warning', () {
        final color = createColor(h: 0, s: 0.10, v: 0.50, isAchromatic: true);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.achromatic),
            isTrue);
      });

      test('non-achromatic color should NOT trigger achromatic warning', () {
        final color = createColor(h: 0, s: 0.80, v: 0.50, isAchromatic: false);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.achromatic),
            isFalse);
      });

      test('achromatic warning has informational message', () {
        final color = createColor(h: 0, s: 0.10, v: 0.50, isAchromatic: true);
        final warnings = service.checkWarnings(color, []);

        final achromatic = warnings
            .firstWhere((w) => w.type == ColorWarningType.achromatic);
        expect(achromatic.title, contains('neutros'));
        expect(achromatic.message, contains('luz e sombra'));
      });
    });

    group('Similarity detection', () {
      test('similar color should trigger similarity warning', () {
        final existingColor = createColor(h: 100, s: 0.50, v: 0.50);
        final newColor =
            createColor(h: 105, s: 0.52, v: 0.52); // Dentro dos limites

        final warnings = service.checkWarnings(newColor, [existingColor]);

        expect(warnings.any((w) => w.type == ColorWarningType.similarExists),
            isTrue);
      });

      test('different color should NOT trigger similarity warning', () {
        final existingColor = createColor(h: 100, s: 0.50, v: 0.50);
        final newColor =
            createColor(h: 200, s: 0.50, v: 0.50); // Hue muito diferente

        final warnings = service.checkWarnings(newColor, [existingColor]);

        expect(warnings.any((w) => w.type == ColorWarningType.similarExists),
            isFalse);
      });

      test('empty existing list should NOT trigger similarity warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.similarExists),
            isFalse);
      });

      test('only first similar color triggers warning (not multiple)', () {
        final existing1 = createColor(h: 100, s: 0.50, v: 0.50);
        final existing2 = createColor(h: 102, s: 0.51, v: 0.51);
        final newColor = createColor(h: 101, s: 0.50, v: 0.50);

        final warnings =
            service.checkWarnings(newColor, [existing1, existing2]);

        final similarWarnings =
            warnings.where((w) => w.type == ColorWarningType.similarExists);
        expect(similarWarnings.length, equals(1));
      });
    });

    group('Priority ordering', () {
      test('warnings should be sorted by priority', () {
        // Criar uma cor que dispara múltiplos avisos
        // Verde (H=100) + similar a uma existente
        final existingColor = createColor(h: 100, s: 0.50, v: 0.50);
        final newColor = createColor(h: 102, s: 0.51, v: 0.51);

        final warnings = service.checkWarnings(newColor, [existingColor]);

        // Deve ter similarExists (priority 0) antes de green (priority 1)
        if (warnings.length >= 2) {
          expect(warnings[0].type.priority,
              lessThanOrEqualTo(warnings[1].type.priority));
        }
      });

      test('similarExists has priority 0', () {
        expect(ColorWarningType.similarExists.priority, equals(0));
      });

      test('problematicGreen has priority 1', () {
        expect(ColorWarningType.problematicGreen.priority, equals(1));
      });

      test('problematicBrown has priority 2', () {
        expect(ColorWarningType.problematicBrown.priority, equals(2));
      });

      test('achromatic has priority 3', () {
        expect(ColorWarningType.achromatic.priority, equals(3));
      });

      test('full priority order: similar > green > brown > achromatic', () {
        final priorities = [
          ColorWarningType.similarExists.priority,
          ColorWarningType.problematicGreen.priority,
          ColorWarningType.problematicBrown.priority,
          ColorWarningType.achromatic.priority,
        ];

        // Verificar que estão em ordem crescente
        for (int i = 0; i < priorities.length - 1; i++) {
          expect(priorities[i], lessThan(priorities[i + 1]));
        }
      });
    });

    group('Multiple warnings scenario', () {
      test('color matching green and similar should return both warnings', () {
        final existingColor = createColor(h: 100, s: 0.50, v: 0.50);
        final newColor =
            createColor(h: 102, s: 0.51, v: 0.51); // Verde e similar

        final warnings = service.checkWarnings(newColor, [existingColor]);

        expect(warnings.any((w) => w.type == ColorWarningType.similarExists),
            isTrue);
        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isTrue);
      });

      test('pure green should return only green warning', () {
        final color = createColor(h: 100, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.length, equals(1));
        expect(warnings[0].type, equals(ColorWarningType.problematicGreen));
      });

      test('achromatic color does not trigger green or brown', () {
        final color = createColor(h: 100, s: 0.05, v: 0.50, isAchromatic: true);
        final warnings = service.checkWarnings(color, []);

        expect(warnings.any((w) => w.type == ColorWarningType.problematicGreen),
            isFalse);
        expect(warnings.any((w) => w.type == ColorWarningType.problematicBrown),
            isFalse);
        expect(warnings.any((w) => w.type == ColorWarningType.achromatic),
            isTrue);
      });

      test('pure red should return no warnings', () {
        final color = createColor(h: 0, s: 0.80, v: 0.80);
        final warnings = service.checkWarnings(color, []);

        expect(warnings, isEmpty);
      });

      test('pure blue should return no warnings', () {
        final color = createColor(h: 240, s: 0.80, v: 0.80);
        final warnings = service.checkWarnings(color, []);

        expect(warnings, isEmpty);
      });
    });

    group('Helper methods', () {
      test('isProblematicGreen returns true for green colors', () {
        final green = createColor(h: 100, s: 0.50, v: 0.50);
        expect(service.isProblematicGreen(green), isTrue);
      });

      test('isProblematicGreen returns false for non-green colors', () {
        final red = createColor(h: 0, s: 0.50, v: 0.50);
        expect(service.isProblematicGreen(red), isFalse);
      });

      test('isProblematicBrown returns true for brown colors', () {
        final brown = createColor(h: 25, s: 0.50, v: 0.40);
        expect(service.isProblematicBrown(brown), isTrue);
      });

      test('isProblematicBrown returns false for non-brown colors', () {
        final blue = createColor(h: 240, s: 0.50, v: 0.50);
        expect(service.isProblematicBrown(blue), isFalse);
      });
    });

    group('Warning messages', () {
      test('green warning has educational message', () {
        final color = createColor(h: 100, s: 0.50, v: 0.50);
        final warnings = service.checkWarnings(color, []);

        final green = warnings
            .firstWhere((w) => w.type == ColorWarningType.problematicGreen);
        expect(green.title, equals('Atenção'));
        expect(green.message, contains('natureza'));
        expect(green.message, contains('grama'));
        expect(green.message, contains('folhas'));
      });

      test('brown warning has educational message', () {
        final color = createColor(h: 25, s: 0.50, v: 0.40);
        final warnings = service.checkWarnings(color, []);

        final brown = warnings
            .firstWhere((w) => w.type == ColorWarningType.problematicBrown);
        expect(brown.title, equals('Atenção'));
        expect(brown.message, contains('terra'));
        expect(brown.message, contains('madeira'));
      });

      test('all warnings are non-blocking', () {
        final greenColor = createColor(h: 100, s: 0.50, v: 0.50);
        final brownColor = createColor(h: 25, s: 0.50, v: 0.40);
        final achromaticColor =
            createColor(h: 0, s: 0.10, v: 0.50, isAchromatic: true);

        final existing = createColor(h: 102, s: 0.51, v: 0.51);

        final greenWarnings = service.checkWarnings(greenColor, [existing]);
        final brownWarnings = service.checkWarnings(brownColor, []);
        final achromaticWarnings =
            service.checkWarnings(achromaticColor, []);

        for (final warning in [...greenWarnings, ...brownWarnings, ...achromaticWarnings]) {
          expect(warning.isBlocking, isFalse,
              reason: '${warning.type} should not be blocking');
        }
      });
    });
  });
}
