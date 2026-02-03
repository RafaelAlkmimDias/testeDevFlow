import '../../../core/storage/storage_service.dart';

/// Repository para gerenciar estado do onboarding
class OnboardingRepository {
  final StorageService _storage;

  OnboardingRepository(this._storage);

  /// Verifica se onboarding foi completado
  Future<bool> isOnboardingCompleted() async {
    return await _storage.getBool(StorageKeys.onboardingCompleted) ?? false;
  }

  /// Marca onboarding como completo
  Future<void> completeOnboarding() async {
    await _storage.setBool(StorageKeys.onboardingCompleted, true);
    await _storage.setString(
      StorageKeys.onboardingCompletedAt,
      DateTime.now().toIso8601String(),
    );
    // Limpa progresso salvo
    await _storage.remove(StorageKeys.onboardingLastSlide);
  }

  /// Reseta onboarding (para configurações - AC5)
  Future<void> resetOnboarding() async {
    await _storage.remove(StorageKeys.onboardingCompleted);
    await _storage.remove(StorageKeys.onboardingCompletedAt);
    await _storage.remove(StorageKeys.onboardingLastSlide);
  }

  /// Salva último slide visto (para retomar - AC6)
  Future<void> saveProgress(int slideIndex) async {
    await _storage.setInt(StorageKeys.onboardingLastSlide, slideIndex);
  }

  /// Obtém último slide visto
  Future<int> getLastSlide() async {
    return await _storage.getInt(StorageKeys.onboardingLastSlide) ?? 0;
  }

  /// Obtém timestamp de conclusão
  Future<DateTime?> getCompletedAt() async {
    final timestamp = await _storage.getString(StorageKeys.onboardingCompletedAt);
    if (timestamp == null) return null;
    return DateTime.tryParse(timestamp);
  }
}
