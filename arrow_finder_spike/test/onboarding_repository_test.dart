import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/core/storage/storage_service.dart';
import 'package:arrow_finder_spike/features/onboarding/data/onboarding_repository.dart';

/// Mock simples do StorageService para testes
class MockStorageService implements StorageService {
  final Map<String, dynamic> _data = {};

  @override
  Future<void> setBool(String key, bool value) async {
    _data[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async {
    return _data[key] as bool?;
  }

  @override
  Future<void> setInt(String key, int value) async {
    _data[key] = value;
  }

  @override
  Future<int?> getInt(String key) async {
    return _data[key] as int?;
  }

  @override
  Future<void> setString(String key, String value) async {
    _data[key] = value;
  }

  @override
  Future<String?> getString(String key) async {
    return _data[key] as String?;
  }

  @override
  Future<void> remove(String key) async {
    _data.remove(key);
  }

  @override
  Future<void> clear() async {
    _data.clear();
  }

  bool containsKey(String key) => _data.containsKey(key);
}

void main() {
  late MockStorageService mockStorage;
  late OnboardingRepository repository;

  setUp(() {
    mockStorage = MockStorageService();
    repository = OnboardingRepository(mockStorage);
  });

  group('OnboardingRepository', () {
    test('isOnboardingCompleted returns false initially', () async {
      final result = await repository.isOnboardingCompleted();
      expect(result, isFalse);
    });

    test('isOnboardingCompleted returns true after completeOnboarding', () async {
      await repository.completeOnboarding();
      final result = await repository.isOnboardingCompleted();
      expect(result, isTrue);
    });

    test('completeOnboarding saves completion timestamp', () async {
      await repository.completeOnboarding();

      final completedAt = await repository.getCompletedAt();
      expect(completedAt, isNotNull);

      // Verifica que o timestamp é recente (últimos 10 segundos)
      final now = DateTime.now();
      expect(completedAt!.difference(now).inSeconds.abs(), lessThan(10));
    });

    test('completeOnboarding clears saved progress', () async {
      // Salvar progresso
      await repository.saveProgress(2);
      expect(await repository.getLastSlide(), equals(2));

      // Completar onboarding
      await repository.completeOnboarding();

      // Progresso deve ser limpo (volta para 0)
      expect(await repository.getLastSlide(), equals(0));
    });

    test('resetOnboarding clears all onboarding data', () async {
      // Completar onboarding primeiro
      await repository.completeOnboarding();
      expect(await repository.isOnboardingCompleted(), isTrue);

      // Reset
      await repository.resetOnboarding();

      // Deve estar como novo
      expect(await repository.isOnboardingCompleted(), isFalse);
      expect(await repository.getCompletedAt(), isNull);
      expect(await repository.getLastSlide(), equals(0));
    });

    test('saveProgress stores slide index', () async {
      await repository.saveProgress(1);
      expect(await repository.getLastSlide(), equals(1));

      await repository.saveProgress(2);
      expect(await repository.getLastSlide(), equals(2));
    });

    test('getLastSlide returns 0 when no progress saved', () async {
      final result = await repository.getLastSlide();
      expect(result, equals(0));
    });

    test('getCompletedAt returns null when not completed', () async {
      final result = await repository.getCompletedAt();
      expect(result, isNull);
    });
  });
}
