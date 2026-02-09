import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/trusted_circle/data/contact_picker_service.dart';
import 'package:moodvoice_flutter/features/trusted_circle/data/trusted_circle_repository.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/trusted_contact.dart';
import 'package:moodvoice_flutter/features/trusted_circle/providers/trusted_circle_providers.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Mock implementation of ContactPickerService for testing
class MockContactPickerService extends ContactPickerService {
  bool permissionGranted = true;
  PickedContact? contactToReturn;

  @override
  Future<bool> hasContactsPermission() async => permissionGranted;

  @override
  Future<bool> requestContactsPermission() async => permissionGranted;

  @override
  Future<PickedContact?> pickContact() async => contactToReturn;
}

/// Mock implementation of TrustedCircleRepository for testing
class MockTrustedCircleRepository extends TrustedCircleRepository {
  MockTrustedCircleRepository()
      : super(
          _DummySharedPreferences(),
          const FlutterSecureStorage(),
        );

  bool _hasSetup = false;
  bool _isSkipped = false;

  @override
  bool hasTrustedCircleSetup() => _hasSetup;

  @override
  bool isSetupSkipped() => _isSkipped;

  @override
  Future<void> saveTrustedContacts(
    List<TrustedContact> contacts,
  ) async {
    _hasSetup = true;
    _isSkipped = false;
  }

  @override
  Future<void> markSetupSkipped() async {
    _hasSetup = true;
    _isSkipped = true;
  }

  @override
  Future<List<TrustedContact>> getTrustedContacts() async => [];
}

/// Dummy SharedPreferences that doesn't need real initialization
/// Only used as placeholder for the mock repository constructor
class _DummySharedPreferences implements SharedPreferences {
  @override
  bool containsKey(String key) => false;

  @override
  Object? get(String key) => null;

  @override
  bool? getBool(String key) => null;

  @override
  double? getDouble(String key) => null;

  @override
  int? getInt(String key) => null;

  @override
  Set<String> getKeys() => {};

  @override
  String? getString(String key) => null;

  @override
  List<String>? getStringList(String key) => null;

  @override
  Future<bool> clear() async => true;

  @override
  Future<bool> commit() async => true;

  @override
  Future<void> reload() async {}

  @override
  Future<bool> remove(String key) async => true;

  @override
  Future<bool> setBool(String key, bool value) async => true;

  @override
  Future<bool> setDouble(String key, double value) async => true;

  @override
  Future<bool> setInt(String key, int value) async => true;

  @override
  Future<bool> setString(String key, String value) async => true;

  @override
  Future<bool> setStringList(String key, List<String> value) async => true;
}

/// Test helper that builds provider overrides for widget tests
/// Handles async SharedPreferences initialization
class TestProviderScopeBuilder {
  late SharedPreferences _prefs;
  final MockContactPickerService _contactPicker = MockContactPickerService();
  final MockTrustedCircleRepository _repository = MockTrustedCircleRepository();

  Future<void> initialize({
    Map<String, Object> initialPrefs = const {},
  }) async {
    SharedPreferences.setMockInitialValues(initialPrefs);
    _prefs = await SharedPreferences.getInstance();
  }

  MockContactPickerService get contactPicker => _contactPicker;
  MockTrustedCircleRepository get repository => _repository;

  List<Override> get overrides => [
        sharedPreferencesProvider.overrideWithValue(_prefs),
        contactPickerServiceProvider.overrideWithValue(_contactPicker),
        trustedCircleRepositoryProvider.overrideWithValue(_repository),
        // Override the FutureProviders to avoid actual async operations
        saveTrustedContactsProvider.overrideWith(
          (ref, contacts) async {
            _repository._hasSetup = true;
            _repository._isSkipped = false;
          },
        ),
        markSetupSkippedProvider.overrideWith(
          (ref) async {
            _repository._hasSetup = true;
            _repository._isSkipped = true;
          },
        ),
      ];
}
