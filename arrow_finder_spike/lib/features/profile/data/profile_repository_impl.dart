import 'dart:convert';

import '../../../core/storage/storage_service.dart';
import '../domain/models/profile_color.dart';
import 'profile_repository.dart';

/// Implementação de ProfileRepository usando StorageService (SharedPreferences)
class ProfileRepositoryImpl implements ProfileRepository {
  final StorageService _storage;

  ProfileRepositoryImpl(this._storage);

  @override
  Future<List<ColorProfile>> getAllProfiles() async {
    final jsonString = await _storage.getString(StorageKeys.colorProfiles);
    if (jsonString == null || jsonString.isEmpty) {
      return [];
    }

    try {
      final List<dynamic> jsonList = json.decode(jsonString);
      final profiles = jsonList
          .map((j) => ColorProfile.fromJson(j as Map<String, dynamic>))
          .toList();

      // Ordenar por data de criação (mais recente primeiro)
      profiles.sort((a, b) => b.createdAt.compareTo(a.createdAt));
      return profiles;
    } catch (e) {
      // Log error, return empty list
      return [];
    }
  }

  @override
  Future<ColorProfile?> getProfileById(String id) async {
    final profiles = await getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.id == id);
    } catch (_) {
      return null;
    }
  }

  @override
  Future<ColorProfile?> getDefaultProfile() async {
    final profiles = await getAllProfiles();
    try {
      return profiles.firstWhere((p) => p.isDefault);
    } catch (_) {
      // Se não há default, retorna o primeiro
      return profiles.isNotEmpty ? profiles.first : null;
    }
  }

  @override
  Future<void> saveProfile(ColorProfile profile) async {
    try {
      final profiles = await getAllProfiles();

      // Verificar se é update ou insert
      final existingIndex = profiles.indexWhere((p) => p.id == profile.id);

      ColorProfile profileToSave = profile;

      if (existingIndex >= 0) {
        // Update: substituir existente
        profiles[existingIndex] = profile;
      } else {
        // Insert: adicionar novo
        // Se é o primeiro perfil, marcar como default
        if (profiles.isEmpty) {
          profileToSave = profile.copyWith(isDefault: true);
        }
        profiles.insert(0, profileToSave); // Mais recente primeiro
      }

      await _saveProfiles(profiles);
    } catch (e) {
      throw ProfileSaveException('Erro ao salvar perfil', e);
    }
  }

  @override
  Future<void> deleteProfile(String id) async {
    final profiles = await getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == id);

    if (index < 0) {
      throw ProfileNotFoundException(id);
    }

    final wasDefault = profiles[index].isDefault;
    profiles.removeAt(index);

    // Se removeu o default, marcar o primeiro como novo default
    if (wasDefault && profiles.isNotEmpty) {
      profiles[0] = profiles[0].copyWith(isDefault: true);
    }

    await _saveProfiles(profiles);
  }

  @override
  Future<void> setDefaultProfile(String id) async {
    final profiles = await getAllProfiles();
    final index = profiles.indexWhere((p) => p.id == id);

    if (index < 0) {
      throw ProfileNotFoundException(id);
    }

    // Desmarcar todos como default, marcar apenas o selecionado
    final updatedProfiles = profiles.map((p) {
      return p.copyWith(isDefault: p.id == id);
    }).toList();

    await _saveProfiles(updatedProfiles);
  }

  @override
  Future<bool> isFirstProfile() async {
    final profiles = await getAllProfiles();
    return profiles.isEmpty;
  }

  @override
  Future<int> getProfileCount() async {
    final profiles = await getAllProfiles();
    return profiles.length;
  }

  /// Persiste lista de perfis no storage
  Future<void> _saveProfiles(List<ColorProfile> profiles) async {
    final jsonList = profiles.map((p) => p.toJson()).toList();
    final jsonString = json.encode(jsonList);
    await _storage.setString(StorageKeys.colorProfiles, jsonString);
  }
}
