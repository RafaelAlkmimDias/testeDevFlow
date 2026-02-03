import 'package:flutter_test/flutter_test.dart';
import 'package:flutter/material.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';

void main() {
  group('ProfileColor', () {
    late ProfileColor redColor;
    late ProfileColor greenColor;
    late ProfileColor blackColor;
    late ProfileColor whiteColor;
    late ProfileColor grayColor;

    setUp(() {
      redColor = ProfileColor(
        id: '1',
        r: 255,
        g: 0,
        b: 0,
        h: 0,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      );

      greenColor = ProfileColor(
        id: '2',
        r: 0,
        g: 255,
        b: 0,
        h: 120,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      );

      blackColor = ProfileColor(
        id: '3',
        r: 20,
        g: 20,
        b: 20,
        h: 0,
        s: 0.0,
        v: 0.08,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );

      whiteColor = ProfileColor(
        id: '4',
        r: 250,
        g: 250,
        b: 250,
        h: 0,
        s: 0.0,
        v: 0.98,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );

      grayColor = ProfileColor(
        id: '5',
        r: 128,
        g: 128,
        b: 128,
        h: 0,
        s: 0.0,
        v: 0.5,
        isAchromatic: true,
        createdAt: DateTime.now(),
      );
    });

    group('colorName', () {
      test('should return correct name for red', () {
        expect(redColor.colorName, 'Vermelho');
      });

      test('should return correct name for green', () {
        expect(greenColor.colorName, 'Verde');
      });

      test('should return Preto for black achromatic color', () {
        expect(blackColor.colorName, 'Preto');
      });

      test('should return Branco for white achromatic color', () {
        expect(whiteColor.colorName, 'Branco');
      });

      test('should return Cinza for gray achromatic color', () {
        expect(grayColor.colorName, 'Cinza');
      });

      test('should return correct names for various hue values', () {
        final colors = [
          (h: 30.0, expected: 'Laranja'),
          (h: 60.0, expected: 'Amarelo'),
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
          expect(color.colorName, test.expected,
              reason: 'Hue ${test.h} should be ${test.expected}');
        }
      });
    });

    group('isSimilarTo', () {
      test('should detect similar chromatic colors', () {
        final color1 = ProfileColor(
          id: '1',
          r: 255,
          g: 0,
          b: 0,
          h: 0,
          s: 1.0,
          v: 1.0,
          createdAt: DateTime.now(),
        );

        final color2 = ProfileColor(
          id: '2',
          r: 250,
          g: 10,
          b: 10,
          h: 5, // Similar hue
          s: 0.96,
          v: 0.98,
          createdAt: DateTime.now(),
        );

        expect(color1.isSimilarTo(color2), isTrue);
      });

      test('should detect different chromatic colors', () {
        expect(redColor.isSimilarTo(greenColor), isFalse);
      });

      test('should detect similar achromatic colors by value', () {
        final darkGray = ProfileColor(
          id: '1',
          r: 51,
          g: 51,
          b: 51,
          h: 0,
          s: 0.0,
          v: 0.2,
          isAchromatic: true,
          createdAt: DateTime.now(),
        );

        final slightlyDarkerGray = ProfileColor(
          id: '2',
          r: 38,
          g: 38,
          b: 38,
          h: 0,
          s: 0.0,
          v: 0.15,
          isAchromatic: true,
          createdAt: DateTime.now(),
        );

        expect(darkGray.isSimilarTo(slightlyDarkerGray), isTrue);
      });

      test('should detect different achromatic colors', () {
        expect(blackColor.isSimilarTo(whiteColor), isFalse);
      });
    });

    group('toColor', () {
      test('should convert to Flutter Color correctly', () {
        final color = redColor.toColor();
        expect(color.red, 255);
        expect(color.green, 0);
        expect(color.blue, 0);
      });
    });

    group('JSON serialization', () {
      test('should serialize to JSON correctly', () {
        final json = redColor.toJson();

        expect(json['id'], '1');
        expect(json['r'], 255);
        expect(json['g'], 0);
        expect(json['b'], 0);
        expect(json['h'], 0);
        expect(json['s'], 1.0);
        expect(json['v'], 1.0);
        expect(json['tolerance'], 0.15);
        expect(json['isAchromatic'], false);
        expect(json['wasCompensated'], false);
        expect(json['createdAt'], isA<String>());
      });

      test('should deserialize from JSON correctly', () {
        final json = redColor.toJson();
        final restored = ProfileColor.fromJson(json);

        expect(restored.id, redColor.id);
        expect(restored.r, redColor.r);
        expect(restored.g, redColor.g);
        expect(restored.b, redColor.b);
        expect(restored.h, redColor.h);
        expect(restored.s, redColor.s);
        expect(restored.v, redColor.v);
        expect(restored.isAchromatic, redColor.isAchromatic);
        expect(restored.wasCompensated, redColor.wasCompensated);
      });
    });

    group('copyWith', () {
      test('should create copy with modified fields', () {
        final modified = redColor.copyWith(
          tolerance: 0.25,
          isAchromatic: true,
        );

        expect(modified.tolerance, 0.25);
        expect(modified.isAchromatic, true);
        expect(modified.r, redColor.r); // Unchanged
        expect(modified.h, redColor.h); // Unchanged
      });
    });

    group('equality', () {
      test('should be equal when ids are the same', () {
        final color1 = ProfileColor(
          id: 'same-id',
          r: 255,
          g: 0,
          b: 0,
          h: 0,
          s: 1.0,
          v: 1.0,
          createdAt: DateTime.now(),
        );

        final color2 = ProfileColor(
          id: 'same-id',
          r: 0,
          g: 255,
          b: 0,
          h: 120,
          s: 1.0,
          v: 1.0,
          createdAt: DateTime.now(),
        );

        expect(color1, equals(color2));
      });

      test('should not be equal when ids are different', () {
        final color1 = ProfileColor(
          id: 'id-1',
          r: 255,
          g: 0,
          b: 0,
          h: 0,
          s: 1.0,
          v: 1.0,
          createdAt: DateTime.now(),
        );

        final color2 = ProfileColor(
          id: 'id-2',
          r: 255,
          g: 0,
          b: 0,
          h: 0,
          s: 1.0,
          v: 1.0,
          createdAt: DateTime.now(),
        );

        expect(color1, isNot(equals(color2)));
      });
    });
  });

  group('ColorProfile', () {
    late ColorProfile profile;
    late ProfileColor color1;
    late ProfileColor color2;

    setUp(() {
      color1 = ProfileColor(
        id: '1',
        r: 255,
        g: 0,
        b: 0,
        h: 0,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      );

      color2 = ProfileColor(
        id: '2',
        r: 0,
        g: 255,
        b: 0,
        h: 120,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      );

      profile = ColorProfile(
        id: 'profile-1',
        name: 'Minhas Flechas',
        colors: [color1],
        createdAt: DateTime.now(),
      );
    });

    test('maxColors should be 5', () {
      expect(ColorProfile.maxColors, 5);
    });

    test('canAddMore should return true when under limit', () {
      expect(profile.canAddMore, isTrue);
    });

    test('canAddMore should return false when at limit', () {
      final fullProfile = ColorProfile(
        id: 'full',
        name: 'Full Profile',
        colors: List.generate(
          5,
          (i) => ProfileColor(
            id: '$i',
            r: i * 50,
            g: i * 50,
            b: i * 50,
            h: i * 60.0,
            s: 0.5,
            v: 0.5,
            createdAt: DateTime.now(),
          ),
        ),
        createdAt: DateTime.now(),
      );

      expect(fullProfile.canAddMore, isFalse);
    });

    test('colorCount should return correct count', () {
      expect(profile.colorCount, 1);
    });

    test('addColor should add color and return new profile', () {
      final newProfile = profile.addColor(color2);

      expect(newProfile.colorCount, 2);
      expect(newProfile.colors.last, color2);
      expect(profile.colorCount, 1); // Original unchanged
    });

    test('addColor should throw when at limit', () {
      final fullProfile = ColorProfile(
        id: 'full',
        name: 'Full Profile',
        colors: List.generate(
          5,
          (i) => ProfileColor(
            id: '$i',
            r: i * 50,
            g: i * 50,
            b: i * 50,
            h: i * 60.0,
            s: 0.5,
            v: 0.5,
            createdAt: DateTime.now(),
          ),
        ),
        createdAt: DateTime.now(),
      );

      expect(
        () => fullProfile.addColor(color2),
        throwsStateError,
      );
    });

    test('removeColor should remove color and return new profile', () {
      final twoColorsProfile = profile.addColor(color2);
      final oneColorProfile = twoColorsProfile.removeColor(color1.id);

      expect(oneColorProfile.colorCount, 1);
      expect(oneColorProfile.colors.first.id, color2.id);
    });

    group('JSON serialization', () {
      test('should serialize to JSON correctly', () {
        final json = profile.toJson();

        expect(json['id'], 'profile-1');
        expect(json['name'], 'Minhas Flechas');
        expect(json['colors'], isA<List>());
        expect((json['colors'] as List).length, 1);
        expect(json['isDefault'], false);
      });

      test('should deserialize from JSON correctly', () {
        final json = profile.toJson();
        final restored = ColorProfile.fromJson(json);

        expect(restored.id, profile.id);
        expect(restored.name, profile.name);
        expect(restored.colorCount, profile.colorCount);
        expect(restored.isDefault, profile.isDefault);
      });
    });

    group('copyWith', () {
      test('should create copy with modified fields', () {
        final modified = profile.copyWith(
          name: 'Novo Nome',
          isDefault: true,
        );

        expect(modified.name, 'Novo Nome');
        expect(modified.isDefault, true);
        expect(modified.id, profile.id); // Unchanged
      });
    });
  });

  group('HSVValue', () {
    test('should have correct equality', () {
      const hsv1 = HSVValue(h: 120, s: 0.5, v: 0.8);
      const hsv2 = HSVValue(h: 120, s: 0.5, v: 0.8);
      const hsv3 = HSVValue(h: 180, s: 0.5, v: 0.8);

      expect(hsv1, equals(hsv2));
      expect(hsv1, isNot(equals(hsv3)));
    });

    test('should have correct hashCode', () {
      const hsv1 = HSVValue(h: 120, s: 0.5, v: 0.8);
      const hsv2 = HSVValue(h: 120, s: 0.5, v: 0.8);

      expect(hsv1.hashCode, hsv2.hashCode);
    });

    test('should have correct toString', () {
      const hsv = HSVValue(h: 120, s: 0.5, v: 0.8);
      expect(hsv.toString(), contains('120'));
      expect(hsv.toString(), contains('50'));
      expect(hsv.toString(), contains('80'));
    });
  });
}
