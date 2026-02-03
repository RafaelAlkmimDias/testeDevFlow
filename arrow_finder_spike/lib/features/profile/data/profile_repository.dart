import '../domain/models/profile_color.dart';

/// Interface abstrata para persistência de perfis
///
/// Permite trocar implementação (SharedPreferences → Hive → SQLite)
/// sem impactar código consumidor.
abstract class ProfileRepository {
  /// Retorna todos os perfis salvos, ordenados por data de criação (mais recente primeiro)
  Future<List<ColorProfile>> getAllProfiles();

  /// Retorna perfil por ID, ou null se não encontrado
  Future<ColorProfile?> getProfileById(String id);

  /// Retorna o perfil marcado como default, ou null se nenhum
  Future<ColorProfile?> getDefaultProfile();

  /// Salva novo perfil ou atualiza existente (por ID)
  ///
  /// Se é o primeiro perfil, marca automaticamente como default.
  /// Throws [ProfileSaveException] em caso de erro de persistência.
  Future<void> saveProfile(ColorProfile profile);

  /// Remove perfil por ID
  ///
  /// Se o perfil removido era default, marca o próximo mais recente como default.
  /// Throws [ProfileNotFoundException] se ID não existir.
  Future<void> deleteProfile(String id);

  /// Define perfil como default (desmarca anterior)
  ///
  /// Throws [ProfileNotFoundException] se ID não existir.
  Future<void> setDefaultProfile(String id);

  /// Verifica se é o primeiro perfil do usuário
  Future<bool> isFirstProfile();

  /// Retorna quantidade de perfis salvos
  Future<int> getProfileCount();
}

/// Exceção para erros de salvamento
class ProfileSaveException implements Exception {
  final String message;
  final Object? cause;

  ProfileSaveException(this.message, [this.cause]);

  @override
  String toString() => 'ProfileSaveException: $message';
}

/// Exceção para perfil não encontrado
class ProfileNotFoundException implements Exception {
  final String profileId;

  ProfileNotFoundException(this.profileId);

  @override
  String toString() => 'ProfileNotFoundException: Profile $profileId not found';
}
