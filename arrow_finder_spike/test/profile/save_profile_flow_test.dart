import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/data/profile_repository.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';
import 'package:arrow_finder_spike/features/profile/presentation/create_profile/name_profile_page.dart';

/// Mock implementation of ProfileRepository for testing
class MockProfileRepository implements ProfileRepository {
  final List<ColorProfile> _profiles = [];
  bool shouldThrowOnSave = false;

  @override
  Future<List<ColorProfile>> getAllProfiles() async {
    return List.from(_profiles);
  }

  @override
  Future<ColorProfile?> getProfileById(String id) async {
    try {
      return _profiles.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ColorProfile?> getDefaultProfile() async {
    try {
      return _profiles.firstWhere((p) => p.isDefault);
    } catch (_) {
      return _profiles.isNotEmpty ? _profiles.first : null;
    }
  }

  @override
  Future<void> saveProfile(ColorProfile profile) async {
    if (shouldThrowOnSave) {
      throw ProfileSaveException('Mock error');
    }

    final index = _profiles.indexWhere((p) => p.id == profile.id);
    if (index >= 0) {
      _profiles[index] = profile;
    } else {
      if (_profiles.isEmpty) {
        _profiles.add(profile.copyWith(isDefault: true));
      } else {
        _profiles.add(profile);
      }
    }
  }

  @override
  Future<void> deleteProfile(String id) async {
    final index = _profiles.indexWhere((p) => p.id == id);
    if (index < 0) {
      throw ProfileNotFoundException(id);
    }
    _profiles.removeAt(index);
  }

  @override
  Future<void> setDefaultProfile(String id) async {
    final index = _profiles.indexWhere((p) => p.id == id);
    if (index < 0) {
      throw ProfileNotFoundException(id);
    }
    for (var i = 0; i < _profiles.length; i++) {
      _profiles[i] = _profiles[i].copyWith(isDefault: i == index);
    }
  }

  @override
  Future<bool> isFirstProfile() async {
    return _profiles.isEmpty;
  }

  @override
  Future<int> getProfileCount() async {
    return _profiles.length;
  }

  void reset() {
    _profiles.clear();
    shouldThrowOnSave = false;
  }
}

void main() {
  late MockProfileRepository mockRepository;

  setUp(() {
    mockRepository = MockProfileRepository();
  });

  tearDown(() {
    mockRepository.reset();
  });

  List<ProfileColor> createTestColors() {
    return [
      ProfileColor(
        id: 'color1',
        r: 255,
        g: 0,
        b: 0,
        h: 0,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      ),
    ];
  }

  group('NameProfilePage', () {
    testWidgets('should show color preview', (tester) async {
      final colors = createTestColors();

      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: colors,
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      expect(find.text('Cores do Perfil'), findsOneWidget);
      expect(find.text('1 cor'), findsOneWidget);
    });

    testWidgets('should disable save button when name is empty', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      // O botão de salvar deve estar desabilitado
      final saveButton = find.text('SALVAR PERFIL');
      expect(saveButton, findsOneWidget);

      // Verificar que o texto "SALVAR PERFIL" existe mas o botão está desabilitado
      // verificando que não encontra enabled button
      final enabledButton = find.byWidgetPredicate((widget) =>
          widget is ElevatedButton && widget.onPressed != null);
      expect(enabledButton, findsNothing);
    });

    testWidgets('should enable save button when name is valid', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      await tester.enterText(
        find.byType(TextFormField),
        'Valid Profile Name',
      );
      await tester.pump();

      // Botão deve estar habilitado
      final enabledButton = find.byWidgetPredicate((widget) =>
          widget is ElevatedButton && widget.onPressed != null);
      expect(enabledButton, findsOneWidget);
    });

    testWidgets('should show character counter', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      expect(find.text('0/30'), findsOneWidget);

      await tester.enterText(find.byType(TextFormField), 'Test');
      await tester.pump();

      expect(find.text('4/30'), findsOneWidget);
    });

    testWidgets('should show warning when no colors', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: [], // Sem cores
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      expect(
        find.text('Adicione pelo menos uma cor ao perfil'),
        findsOneWidget,
      );
    });

    testWidgets('should show loading state when saving', (tester) async {
      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (_) {},
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'Test Profile');
      await tester.pump();

      await tester.tap(find.text('SALVAR PERFIL'));
      await tester.pump();

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text('SALVANDO...'), findsOneWidget);
    });

    testWidgets('should call onSaveSuccess when save succeeds', (tester) async {
      ColorProfile? savedProfile;

      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (profile) => savedProfile = profile,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'My Profile');
      await tester.pump();

      await tester.tap(find.text('SALVAR PERFIL'));
      // Usar pump com duração para evitar timeout
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(savedProfile, isNotNull);
      expect(savedProfile!.name, 'My Profile');
      expect(savedProfile!.colors.length, 1);
    });

    testWidgets('should show snackbar when save fails', (tester) async {
      mockRepository.shouldThrowOnSave = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NameProfilePage(
              colors: createTestColors(),
              repository: mockRepository,
              onBack: () {},
              onSaveSuccess: (_) {},
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'Test Profile');
      await tester.pump();

      await tester.tap(find.text('SALVAR PERFIL'));
      await tester.pumpAndSettle();

      expect(find.textContaining('Erro ao salvar'), findsOneWidget);
    });

    testWidgets('should re-enable button after save error', (tester) async {
      mockRepository.shouldThrowOnSave = true;

      await tester.pumpWidget(
        MaterialApp(
          home: Scaffold(
            body: NameProfilePage(
              colors: createTestColors(),
              repository: mockRepository,
              onBack: () {},
              onSaveSuccess: (_) {},
            ),
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'Test Profile');
      await tester.pump();

      await tester.tap(find.text('SALVAR PERFIL'));
      await tester.pumpAndSettle();

      // Botão deve voltar a estar habilitado
      final enabledButton = find.byWidgetPredicate((widget) =>
          widget is ElevatedButton && widget.onPressed != null);
      expect(enabledButton, findsOneWidget);
    });

    testWidgets('should mark first profile as default', (tester) async {
      ColorProfile? savedProfile;

      await tester.pumpWidget(
        MaterialApp(
          home: NameProfilePage(
            colors: createTestColors(),
            repository: mockRepository,
            onBack: () {},
            onSaveSuccess: (profile) => savedProfile = profile,
          ),
        ),
      );

      await tester.enterText(find.byType(TextFormField), 'First Profile');
      await tester.pump();

      await tester.tap(find.text('SALVAR PERFIL'));
      // Usar pump com duração para evitar timeout
      await tester.pump(const Duration(milliseconds: 100));
      await tester.pump(const Duration(milliseconds: 500));

      expect(savedProfile, isNotNull);
      expect(savedProfile!.isDefault, true);
    });
  });
}
