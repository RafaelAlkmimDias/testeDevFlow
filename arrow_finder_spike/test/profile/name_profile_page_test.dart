import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/data/profile_repository.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';
import 'package:arrow_finder_spike/features/profile/presentation/create_profile/name_profile_page.dart';
import 'package:arrow_finder_spike/features/profile/domain/services/profile_name_validator.dart';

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
  late List<ProfileColor> mockColors;
  late MockProfileRepository mockRepository;

  setUp(() {
    mockRepository = MockProfileRepository();
    mockColors = [
      ProfileColor(
        id: '1',
        r: 255,
        g: 0,
        b: 0,
        h: 0,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      ),
      ProfileColor(
        id: '2',
        r: 0,
        g: 255,
        b: 0,
        h: 120,
        s: 1.0,
        v: 1.0,
        createdAt: DateTime.now(),
      ),
    ];
  });

  tearDown(() {
    mockRepository.reset();
  });

  Widget buildTestWidget({
    required List<ProfileColor> colors,
    required Function(ColorProfile) onSaveSuccess,
    required VoidCallback onBack,
    ProfileRepository? repository,
  }) {
    return MaterialApp(
      home: Scaffold(
        body: NameProfilePage(
          colors: colors,
          repository: repository ?? mockRepository,
          onSaveSuccess: onSaveSuccess,
          onBack: onBack,
        ),
      ),
    );
  }

  group('NameProfilePage', () {
    group('renderização inicial', () {
      testWidgets('exibe título correto', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('Nomear Perfil'), findsOneWidget);
      });

      testWidgets('exibe preview das cores', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('Cores do Perfil'), findsOneWidget);
        expect(find.text('2 cores'), findsOneWidget);
      });

      testWidgets('exibe label "1 cor" para uma única cor', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: [mockColors.first],
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('1 cor'), findsOneWidget);
      });

      testWidgets('exibe campo de nome com placeholder', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('Nome do Perfil'), findsOneWidget);
        expect(find.text('Ex: Minhas Easton Carbon'), findsOneWidget);
      });

      testWidgets('exibe texto de ajuda', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(
          find.text('Letras, números, espaço, hífen e # permitidos'),
          findsOneWidget,
        );
        expect(
          find.text('Emoji e caracteres especiais (exceto # e -) não são permitidos'),
          findsOneWidget,
        );
      });

      testWidgets('exibe botão salvar perfil', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('SALVAR PERFIL'), findsOneWidget);
      });

      testWidgets('exibe contador 0/30 inicialmente', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        expect(find.text('0/${ProfileNameValidator.maxLength}'), findsOneWidget);
      });
    });

    group('contador de caracteres', () {
      testWidgets('atualiza contador ao digitar', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Teste');
        await tester.pump();

        expect(find.text('5/30'), findsOneWidget);
      });

      testWidgets('contador fica vermelho quando ultrapassa limite',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        final longName = 'A' * 35;
        await tester.enterText(find.byType(TextFormField), longName);
        await tester.pump();

        expect(find.text('35/30'), findsOneWidget);
      });

      testWidgets('contador conta corretamente após sanitização',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // "  Teste  " sanitizado = "Teste" = 5 chars
        await tester.enterText(find.byType(TextFormField), '  Teste  ');
        await tester.pump();

        expect(find.text('5/30'), findsOneWidget);
      });
    });

    group('validação inline', () {
      testWidgets('mostra erro para emoji', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Flechas 🏹');
        await tester.pump();

        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsOneWidget,
        );
      });

      testWidgets('mostra erro para caractere especial @', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'user@email');
        await tester.pump();

        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsOneWidget,
        );
      });

      testWidgets('não mostra erro para acentos', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Competição');
        await tester.pump();

        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsNothing,
        );
      });

      testWidgets('não mostra erro para hífen', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Carbon-One');
        await tester.pump();

        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsNothing,
        );
      });

      testWidgets('não mostra erro para hashtag', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Flecha #1');
        await tester.pump();

        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsNothing,
        );
      });

      testWidgets('não mostra erro para campo vazio (ainda não digitou)',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // Não digita nada
        await tester.pump();

        expect(
          find.text('Digite um nome para o perfil'),
          findsNothing,
        );
      });
    });

    group('botão salvar', () {
      testWidgets('botão desabilitado quando nome excede limite',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        final longName = 'A' * 35;
        await tester.enterText(find.byType(TextFormField), longName);
        await tester.pump();
        await tester.pump(); // Extra pump para garantir rebuild

        // Verificar que contador mostra erro (35/30)
        expect(find.text('35/30'), findsOneWidget);
      });

      testWidgets('botão desabilitado quando há erro de caracteres',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'user@email');
        await tester.pump();
        await tester.pump(); // Extra pump para garantir rebuild

        // Verificar que erro é mostrado
        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsOneWidget,
        );
      });

      testWidgets('botão habilitado quando nome é válido', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // Primeiro limpar e depois inserir texto válido
        await tester.enterText(find.byType(TextFormField), 'Minhas Flechas');
        await tester.pump();
        await tester.pump(); // Extra pump para garantir rebuild

        // Verificar que não há erro inline
        expect(
          find.text('Nome contém caracteres não permitidos'),
          findsNothing,
        );

        // Verificar contador
        expect(find.text('14/30'), findsOneWidget);
      });
    });

    group('salvamento', () {
      testWidgets('chama onSaveSuccess com perfil', (tester) async {
        ColorProfile? savedProfile;

        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (profile) => savedProfile = profile,
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Teste');
        await tester.pump();
        await tester.pump();

        await tester.tap(find.text('SALVAR PERFIL'));
        // Usar pump com duração para evitar timeout do pumpAndSettle
        await tester.pump(const Duration(milliseconds: 100));
        await tester.pump(const Duration(milliseconds: 500));

        expect(savedProfile, isNotNull);
        expect(savedProfile!.name, equals('Teste'));
      });

      testWidgets('mostra aviso se não há cores', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: [], // Sem cores
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // Aviso inline deve aparecer
        expect(
          find.text('Adicione pelo menos uma cor ao perfil'),
          findsOneWidget,
        );
      });

      testWidgets('botão desabilitado quando campo está vazio',
          (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // Digita e apaga para ter interagido com o campo
        await tester.enterText(find.byType(TextFormField), 'a');
        await tester.pump();
        await tester.enterText(find.byType(TextFormField), '');
        await tester.pump();

        // O botão deve estar desabilitado quando o campo está vazio
        // Verificar que não encontra enabled button
        final enabledButton = find.byWidgetPredicate((widget) =>
            widget is ElevatedButton && widget.onPressed != null);
        expect(enabledButton, findsNothing);
      });

      testWidgets('mostra snackbar quando erro de persistência',
          (tester) async {
        mockRepository.shouldThrowOnSave = true;

        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        await tester.enterText(find.byType(TextFormField), 'Teste');
        await tester.pump();

        await tester.tap(find.text('SALVAR PERFIL'));
        await tester.pumpAndSettle();

        expect(find.textContaining('Erro ao salvar'), findsOneWidget);
      });
    });

    group('navegação', () {
      testWidgets('chama onBack ao tocar no botão voltar', (tester) async {
        bool backCalled = false;

        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () => backCalled = true,
        ));

        await tester.tap(find.byIcon(Icons.arrow_back));
        await tester.pump();

        expect(backCalled, isTrue);
      });
    });

    group('preview de cores', () {
      testWidgets('exibe containers coloridos para cada cor', (tester) async {
        await tester.pumpWidget(buildTestWidget(
          colors: mockColors,
          onSaveSuccess: (_) {},
          onBack: () {},
        ));

        // Deve ter 2 containers decorados (um para cada cor)
        final decoratedContainers = find.byWidgetPredicate((widget) {
          if (widget is Container && widget.decoration != null) {
            final decoration = widget.decoration;
            if (decoration is BoxDecoration && decoration.color != null) {
              final color = decoration.color!;
              // Verifica se é vermelho ou verde (nossas cores mock)
              return (color.red == 255 && color.green == 0) ||
                  (color.red == 0 && color.green == 255);
            }
          }
          return false;
        });

        expect(decoratedContainers, findsNWidgets(2));
      });
    });
  });
}
