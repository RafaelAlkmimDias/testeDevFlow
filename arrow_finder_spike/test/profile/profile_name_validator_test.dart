import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/features/profile/domain/services/profile_name_validator.dart';

void main() {
  late ProfileNameValidator validator;

  setUp(() {
    validator = ProfileNameValidator();
  });

  group('ProfileNameValidator', () {
    group('validate - nomes válidos', () {
      test('aceita nome alfanumérico simples', () {
        final result = validator.validate('Flechas 2024');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Flechas 2024'));
        expect(result.errorMessage, isNull);
        expect(result.errorType, isNull);
      });

      test('aceita nome com acentos', () {
        final result = validator.validate('Competição João');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Competição João'));
      });

      test('aceita nome com cedilha', () {
        final result = validator.validate('Açaí Pará');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Açaí Pará'));
      });

      test('aceita nome com hífen', () {
        final result = validator.validate('Carbon-One');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Carbon-One'));
      });

      test('aceita nome com hashtag', () {
        final result = validator.validate('Flecha #1');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Flecha #1'));
      });

      test('aceita nome com hífen e hashtag', () {
        final result = validator.validate('Flecha #1-Pro');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Flecha #1-Pro'));
      });

      test('aceita nome com 30 caracteres exatos', () {
        final name = 'A' * 30;
        final result = validator.validate(name);
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue?.length, equals(30));
      });

      test('aceita nome com 1 caractere', () {
        final result = validator.validate('A');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('A'));
      });

      test('aceita nome apenas numérico', () {
        final result = validator.validate('123');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('123'));
      });

      test('aceita nome apenas hífens', () {
        final result = validator.validate('---');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('---'));
      });

      test('aceita nome com múltiplos acentos', () {
        final result = validator.validate('Pé Ação Nãó');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('Pé Ação Nãó'));
      });

      test('aceita nome com letras maiúsculas e minúsculas', () {
        final result = validator.validate('MinHaS FleChAs');
        expect(result.isValid, isTrue);
        expect(result.sanitizedValue, equals('MinHaS FleChAs'));
      });
    });

    group('validate - nomes inválidos (vazios)', () {
      test('rejeita nome vazio', () {
        final result = validator.validate('');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.empty));
        expect(result.errorMessage, equals('Digite um nome para o perfil'));
        expect(result.sanitizedValue, isNull);
      });

      test('rejeita nome null', () {
        final result = validator.validate(null);
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.empty));
        expect(result.errorMessage, equals('Digite um nome para o perfil'));
      });

      test('rejeita nome só com espaços', () {
        final result = validator.validate('   ');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.empty));
      });

      test('rejeita nome só com tabs', () {
        final result = validator.validate('\t\t');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.empty));
      });
    });

    group('validate - nomes inválidos (muito longo)', () {
      test('rejeita nome com 31 caracteres', () {
        final name = 'A' * 31;
        final result = validator.validate(name);
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.tooLong));
        expect(result.errorMessage,
            equals('Nome do perfil deve ter no máximo 30 caracteres'));
      });

      test('rejeita nome com 50 caracteres', () {
        final name = 'A' * 50;
        final result = validator.validate(name);
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.tooLong));
      });
    });

    group('validate - nomes inválidos (emoji)', () {
      test('rejeita nome com emoji de arco', () {
        final result = validator.validate('Flechas 🏹');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
        expect(
            result.errorMessage, equals('Nome contém caracteres não permitidos'));
      });

      test('rejeita nome que é só emoji', () {
        final result = validator.validate('🏹🎯');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com emoji no meio', () {
        final result = validator.validate('Flecha 🏹 Pro');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com emoji de coração', () {
        final result = validator.validate('Flechas ❤️');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });
    });

    group('validate - nomes inválidos (caracteres especiais)', () {
      test('rejeita nome com @', () {
        final result = validator.validate('user@email');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com barra', () {
        final result = validator.validate('flecha/seta');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com contrabarra', () {
        final result = validator.validate('flecha\\seta');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com parênteses', () {
        final result = validator.validate('Flecha (1)');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com colchetes', () {
        final result = validator.validate('Flecha [nova]');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com exclamação', () {
        final result = validator.validate('Flecha!');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com ponto', () {
        final result = validator.validate('Flecha.nova');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com vírgula', () {
        final result = validator.validate('Flecha, nova');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com asterisco', () {
        final result = validator.validate('Flecha*Pro');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com cifrão', () {
        final result = validator.validate('Flecha\$100');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com porcentagem', () {
        final result = validator.validate('Flecha 100%');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com aspas simples', () {
        final result = validator.validate("Flecha's");
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });

      test('rejeita nome com aspas duplas', () {
        final result = validator.validate('Flecha "Pro"');
        expect(result.isValid, isFalse);
        expect(result.errorType, equals(ProfileNameError.invalidChars));
      });
    });

    group('sanitize', () {
      test('aplica trim em espaços no início', () {
        expect(validator.sanitize('  Teste'), equals('Teste'));
      });

      test('aplica trim em espaços no fim', () {
        expect(validator.sanitize('Teste  '), equals('Teste'));
      });

      test('aplica trim em ambos os lados', () {
        expect(validator.sanitize('  Teste  '), equals('Teste'));
      });

      test('normaliza espaços múltiplos para um único', () {
        expect(validator.sanitize('Minha    Flecha'), equals('Minha Flecha'));
      });

      test('normaliza 3 espaços', () {
        expect(validator.sanitize('A   B'), equals('A B'));
      });

      test('normaliza múltiplos grupos de espaços', () {
        expect(validator.sanitize('A   B   C'), equals('A B C'));
      });

      test('remove caracteres invisíveis zero-width space', () {
        expect(validator.sanitize('Teste\u200B'), equals('Teste'));
      });

      test('remove caracteres invisíveis BOM', () {
        expect(validator.sanitize('Teste\uFEFF'), equals('Teste'));
      });

      test('remove caracteres invisíveis RTL marker', () {
        expect(validator.sanitize('Teste\u200E'), equals('Teste'));
      });

      test('remove caracteres invisíveis LTR marker', () {
        expect(validator.sanitize('Teste\u200F'), equals('Teste'));
      });

      test('remove caracteres invisíveis soft hyphen', () {
        expect(validator.sanitize('Teste\u00AD'), equals('Teste'));
      });

      test('preserva acentos', () {
        expect(validator.sanitize('Competição'), equals('Competição'));
      });

      test('preserva hífen', () {
        expect(validator.sanitize('Carbon-One'), equals('Carbon-One'));
      });

      test('preserva hashtag', () {
        expect(validator.sanitize('Flecha #1'), equals('Flecha #1'));
      });

      test('combina trim e normalização de espaços', () {
        expect(
            validator.sanitize('  Minha    Flecha  '), equals('Minha Flecha'));
      });
    });

    group('isCharAllowed', () {
      test('permite letras minúsculas', () {
        expect(validator.isCharAllowed('a'), isTrue);
        expect(validator.isCharAllowed('z'), isTrue);
      });

      test('permite letras maiúsculas', () {
        expect(validator.isCharAllowed('A'), isTrue);
        expect(validator.isCharAllowed('Z'), isTrue);
      });

      test('permite acentos', () {
        expect(validator.isCharAllowed('á'), isTrue);
        expect(validator.isCharAllowed('é'), isTrue);
        expect(validator.isCharAllowed('ç'), isTrue);
        expect(validator.isCharAllowed('ñ'), isTrue);
        expect(validator.isCharAllowed('ü'), isTrue);
      });

      test('permite números', () {
        expect(validator.isCharAllowed('0'), isTrue);
        expect(validator.isCharAllowed('9'), isTrue);
      });

      test('permite hífen', () {
        expect(validator.isCharAllowed('-'), isTrue);
      });

      test('permite hashtag', () {
        expect(validator.isCharAllowed('#'), isTrue);
      });

      test('permite espaço', () {
        expect(validator.isCharAllowed(' '), isTrue);
      });

      test('rejeita emoji', () {
        expect(validator.isCharAllowed('🏹'), isFalse);
      });

      test('rejeita @', () {
        expect(validator.isCharAllowed('@'), isFalse);
      });

      test('rejeita ponto', () {
        expect(validator.isCharAllowed('.'), isFalse);
      });

      test('permite string vazia', () {
        expect(validator.isCharAllowed(''), isTrue);
      });
    });

    group('countValidChars', () {
      test('conta corretamente nome simples', () {
        expect(validator.countValidChars('Teste'), equals(5));
      });

      test('conta corretamente após trim', () {
        expect(validator.countValidChars('  Teste  '), equals(5));
      });

      test('conta corretamente com espaços internos', () {
        expect(validator.countValidChars('A B C'), equals(5));
      });

      test('conta corretamente após normalização de espaços', () {
        // "ABC   DEF" vira "ABC DEF" = 7 chars
        expect(validator.countValidChars('ABC   DEF'), equals(7));
      });

      test('conta corretamente nome com acentos', () {
        expect(validator.countValidChars('Ação'), equals(4));
      });

      test('retorna zero para string vazia', () {
        expect(validator.countValidChars(''), equals(0));
      });

      test('retorna zero para só espaços', () {
        expect(validator.countValidChars('   '), equals(0));
      });
    });

    group('ValidationResult', () {
      test('toString para resultado válido', () {
        final result = validator.validate('Teste');
        expect(result.toString(), equals('ValidationResult.valid(Teste)'));
      });

      test('toString para resultado inválido', () {
        final result = validator.validate('');
        expect(
          result.toString(),
          equals(
              'ValidationResult.invalid(ProfileNameError.empty: Digite um nome para o perfil)'),
        );
      });
    });

    group('constantes', () {
      test('minLength é 1', () {
        expect(ProfileNameValidator.minLength, equals(1));
      });

      test('maxLength é 30', () {
        expect(ProfileNameValidator.maxLength, equals(30));
      });
    });
  });
}
