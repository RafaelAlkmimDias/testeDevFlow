import 'package:flutter_test/flutter_test.dart';
import 'package:arrow_finder_spike/core/storage/storage_service.dart';
import 'package:arrow_finder_spike/features/profile/data/profile_repository.dart';
import 'package:arrow_finder_spike/features/profile/data/profile_repository_impl.dart';
import 'package:arrow_finder_spike/features/profile/domain/models/profile_color.dart';

/// Mock implementation of StorageService for testing
class MockStorageService implements StorageService {
  final Map<String, dynamic> _storage = {};

  @override
  Future<void> setBool(String key, bool value) async {
    _storage[key] = value;
  }

  @override
  Future<bool?> getBool(String key) async {
    return _storage[key] as bool?;
  }

  @override
  Future<void> setInt(String key, int value) async {
    _storage[key] = value;
  }

  @override
  Future<int?> getInt(String key) async {
    return _storage[key] as int?;
  }

  @override
  Future<void> setString(String key, String value) async {
    _storage[key] = value;
  }

  @override
  Future<String?> getString(String key) async {
    return _storage[key] as String?;
  }

  @override
  Future<void> remove(String key) async {
    _storage.remove(key);
  }

  @override
  Future<void> clear() async {
    _storage.clear();
  }

  void reset() {
    _storage.clear();
  }
}

void main() {
  late MockStorageService mockStorage;
  late ProfileRepositoryImpl repository;

  setUp(() {
    mockStorage = MockStorageService();
    repository = ProfileRepositoryImpl(mockStorage);
  });

  tearDown(() {
    mockStorage.reset();
  });

  ColorProfile createTestProfile({
    String? id,
    String name = 'Test Profile',
    bool isDefault = false,
  }) {
    return ColorProfile(
      id: id ?? DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      colors: [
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
      ],
      createdAt: DateTime.now(),
      isDefault: isDefault,
    );
  }

  group('ProfileRepositoryImpl', () {
    group('getAllProfiles', () {
      test('should return empty list when no profiles exist', () async {
        final profiles = await repository.getAllProfiles();
        expect(profiles, isEmpty);
      });

      test('should return profiles ordered by creation date (newest first)',
          () async {
        final profile1 = ColorProfile(
          id: '1',
          name: 'Profile 1',
          colors: [],
          createdAt: DateTime(2024, 1, 1),
        );
        final profile2 = ColorProfile(
          id: '2',
          name: 'Profile 2',
          colors: [],
          createdAt: DateTime(2024, 1, 2),
        );

        await repository.saveProfile(profile1);
        await repository.saveProfile(profile2);

        final profiles = await repository.getAllProfiles();

        expect(profiles.length, 2);
        expect(profiles[0].id, '2'); // Mais recente primeiro
        expect(profiles[1].id, '1');
      });
    });

    group('getProfileById', () {
      test('should return profile when it exists', () async {
        final profile = createTestProfile(id: 'test-id');
        await repository.saveProfile(profile);

        final result = await repository.getProfileById('test-id');

        expect(result, isNotNull);
        expect(result!.id, 'test-id');
      });

      test('should return null when profile does not exist', () async {
        final result = await repository.getProfileById('non-existent');
        expect(result, isNull);
      });
    });

    group('getDefaultProfile', () {
      test('should return default profile when one exists', () async {
        final profile1 = createTestProfile(id: '1', isDefault: false);
        final profile2 = createTestProfile(id: '2', isDefault: true);

        await repository.saveProfile(profile1);
        await repository.saveProfile(profile2);

        final defaultProfile = await repository.getDefaultProfile();

        expect(defaultProfile, isNotNull);
        expect(defaultProfile!.id, '2');
        expect(defaultProfile.isDefault, true);
      });

      test('should return first profile when no default is set', () async {
        final profile = createTestProfile(id: '1', isDefault: false);
        await repository.saveProfile(profile);

        final defaultProfile = await repository.getDefaultProfile();

        expect(defaultProfile, isNotNull);
        expect(defaultProfile!.id, '1');
      });

      test('should return null when no profiles exist', () async {
        final defaultProfile = await repository.getDefaultProfile();
        expect(defaultProfile, isNull);
      });
    });

    group('saveProfile', () {
      test('should save new profile', () async {
        final profile = createTestProfile(id: 'new-profile');

        await repository.saveProfile(profile);

        final profiles = await repository.getAllProfiles();
        expect(profiles.length, 1);
        expect(profiles[0].id, 'new-profile');
      });

      test('should mark first profile as default automatically', () async {
        final profile = createTestProfile(id: 'first', isDefault: false);

        await repository.saveProfile(profile);

        final profiles = await repository.getAllProfiles();
        expect(profiles[0].isDefault, true);
      });

      test('should not mark second profile as default', () async {
        final profile1 = createTestProfile(id: '1');
        final profile2 = createTestProfile(id: '2', isDefault: false);

        await repository.saveProfile(profile1);
        await repository.saveProfile(profile2);

        final profiles = await repository.getAllProfiles();
        final second = profiles.firstWhere((p) => p.id == '2');
        expect(second.isDefault, false);
      });

      test('should update existing profile', () async {
        final profile = createTestProfile(id: 'update-test', name: 'Original');
        await repository.saveProfile(profile);

        final updated = profile.copyWith(name: 'Updated');
        await repository.saveProfile(updated);

        final profiles = await repository.getAllProfiles();
        expect(profiles.length, 1);
        expect(profiles[0].name, 'Updated');
      });
    });

    group('deleteProfile', () {
      test('should delete existing profile', () async {
        final profile = createTestProfile(id: 'to-delete');
        await repository.saveProfile(profile);

        await repository.deleteProfile('to-delete');

        final profiles = await repository.getAllProfiles();
        expect(profiles, isEmpty);
      });

      test('should throw ProfileNotFoundException when profile does not exist',
          () async {
        expect(
          () => repository.deleteProfile('non-existent'),
          throwsA(isA<ProfileNotFoundException>()),
        );
      });

      test('should reassign default when deleting default profile', () async {
        final profile1 = createTestProfile(id: '1');
        final profile2 = createTestProfile(id: '2');

        await repository.saveProfile(profile1); // Será default
        await repository.saveProfile(profile2);

        await repository.deleteProfile('1');

        final profiles = await repository.getAllProfiles();
        expect(profiles.length, 1);
        expect(profiles[0].id, '2');
        expect(profiles[0].isDefault, true);
      });
    });

    group('setDefaultProfile', () {
      test('should set profile as default and unset others', () async {
        final profile1 = createTestProfile(id: '1');
        final profile2 = createTestProfile(id: '2');

        await repository.saveProfile(profile1); // Será default
        await repository.saveProfile(profile2);

        await repository.setDefaultProfile('2');

        final profiles = await repository.getAllProfiles();
        final p1 = profiles.firstWhere((p) => p.id == '1');
        final p2 = profiles.firstWhere((p) => p.id == '2');

        expect(p1.isDefault, false);
        expect(p2.isDefault, true);
      });

      test('should throw ProfileNotFoundException when profile does not exist',
          () async {
        expect(
          () => repository.setDefaultProfile('non-existent'),
          throwsA(isA<ProfileNotFoundException>()),
        );
      });
    });

    group('isFirstProfile', () {
      test('should return true when no profiles exist', () async {
        final isFirst = await repository.isFirstProfile();
        expect(isFirst, true);
      });

      test('should return false when profiles exist', () async {
        await repository.saveProfile(createTestProfile());

        final isFirst = await repository.isFirstProfile();
        expect(isFirst, false);
      });
    });

    group('getProfileCount', () {
      test('should return 0 when no profiles exist', () async {
        final count = await repository.getProfileCount();
        expect(count, 0);
      });

      test('should return correct count', () async {
        await repository.saveProfile(createTestProfile(id: '1'));
        await repository.saveProfile(createTestProfile(id: '2'));
        await repository.saveProfile(createTestProfile(id: '3'));

        final count = await repository.getProfileCount();
        expect(count, 3);
      });
    });

    group('persistence', () {
      test('should persist profiles across repository instances', () async {
        final profile = createTestProfile(id: 'persist-test', name: 'Persist');
        await repository.saveProfile(profile);

        // Criar nova instância do repositório com o mesmo storage
        final newRepository = ProfileRepositoryImpl(mockStorage);

        final profiles = await newRepository.getAllProfiles();
        expect(profiles.length, 1);
        expect(profiles[0].id, 'persist-test');
        expect(profiles[0].name, 'Persist');
      });

      test('should handle corrupted storage gracefully', () async {
        // Simular dados corrompidos
        await mockStorage.setString(StorageKeys.colorProfiles, 'invalid json');

        final profiles = await repository.getAllProfiles();
        expect(profiles, isEmpty);
      });
    });
  });
}
