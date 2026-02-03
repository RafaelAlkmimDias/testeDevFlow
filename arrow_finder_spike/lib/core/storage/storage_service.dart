/// Interface abstrata para storage
/// Permite trocar implementação (SharedPrefs, Hive, etc) sem mudar código consumer
abstract class StorageService {
  Future<void> setBool(String key, bool value);
  Future<bool?> getBool(String key);
  Future<void> setInt(String key, int value);
  Future<int?> getInt(String key);
  Future<void> setString(String key, String value);
  Future<String?> getString(String key);
  Future<void> remove(String key);
  Future<void> clear();
}

/// Chaves de armazenamento para o app
abstract class StorageKeys {
  static const String onboardingCompleted = 'onboarding_completed';
  static const String onboardingCompletedAt = 'onboarding_completed_at';
  static const String onboardingLastSlide = 'onboarding_last_slide';
  static const String colorProfiles = 'color_profiles';
}
