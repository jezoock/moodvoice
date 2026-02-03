import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';
import 'package:moodvoice_flutter/features/auth/data/pin_auth_service.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart';

/// Unit tests for PinAuthService
/// Task 11.1: PIN authentication service tests
void main() {
  late PinAuthService pinAuthService;
  late SecureStorageService mockSecureStorage;
  late Map<String, String> storageData;

  setUp(() {
    storageData = {};

    // Create a mock secure storage using the test constructor
    mockSecureStorage = _MockSecureStorageService(storageData);
    pinAuthService = PinAuthService(secureStorage: mockSecureStorage);
  });

  group('PinAuthService', () {
    group('setupPin', () {
      test('should succeed with valid 6-digit PIN', () async {
        final result = await pinAuthService.setupPin('123456');

        expect(result, isA<PinSetupSuccess>());
        expect(storageData.containsKey('pin_hash'), isTrue);
        expect(storageData.containsKey('pin_salt'), isTrue);
      });

      test('should fail with PIN shorter than 6 digits', () async {
        final result = await pinAuthService.setupPin('12345');

        expect(result, isA<PinSetupInvalidFormat>());
      });

      test('should fail with PIN longer than 6 digits', () async {
        final result = await pinAuthService.setupPin('1234567');

        expect(result, isA<PinSetupInvalidFormat>());
      });

      test('should fail with non-numeric PIN', () async {
        final result = await pinAuthService.setupPin('12345a');

        expect(result, isA<PinSetupInvalidFormat>());
      });

      test('should fail with empty PIN', () async {
        final result = await pinAuthService.setupPin('');

        expect(result, isA<PinSetupInvalidFormat>());
      });
    });

    group('verifyPin', () {
      test('should succeed with correct PIN', () async {
        // Setup PIN first
        await pinAuthService.setupPin('654321');

        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
        );

        final result = await pinAuthService.verifyPin('654321', profile);

        expect(result, isA<PinVerifySuccess>());
      });

      test('should fail with incorrect PIN', () async {
        // Setup PIN first
        await pinAuthService.setupPin('654321');

        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
        );

        final result = await pinAuthService.verifyPin('123456', profile);

        expect(result, isA<PinVerifyIncorrect>());
      });

      test('should return not set up if no PIN stored', () async {
        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
        );

        final result = await pinAuthService.verifyPin('123456', profile);

        expect(result, isA<PinVerifyNotSetUp>());
      });

      test('should return locked out if user is locked', () async {
        await pinAuthService.setupPin('654321');

        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
          lockedUntil: DateTime.now().add(const Duration(seconds: 30)),
        );

        final result = await pinAuthService.verifyPin('654321', profile);

        expect(result, isA<PinVerifyLockedOut>());
        expect((result as PinVerifyLockedOut).secondsRemaining, greaterThan(0));
      });

      test('should fail with invalid format PIN during verification', () async {
        await pinAuthService.setupPin('654321');

        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
        );

        final result = await pinAuthService.verifyPin('abc', profile);

        expect(result, isA<PinVerifyInvalidFormat>());
      });
    });

    group('PIN hashing', () {
      test('should produce consistent hash for same PIN and salt', () async {
        // Setup a PIN
        await pinAuthService.setupPin('111111');

        final profile = UserProfile(
          id: 'test-user',
          authMethod: AuthMethod.pin,
          createdAt: DateTime.now(),
        );

        // Verify multiple times - should always work
        final result1 = await pinAuthService.verifyPin('111111', profile);
        final result2 = await pinAuthService.verifyPin('111111', profile);
        final result3 = await pinAuthService.verifyPin('111111', profile);

        expect(result1, isA<PinVerifySuccess>());
        expect(result2, isA<PinVerifySuccess>());
        expect(result3, isA<PinVerifySuccess>());
      });

      test('should produce different hashes for different PINs', () async {
        // Setup two different PINs (using clearPin between)
        await pinAuthService.setupPin('111111');
        final hash1 = storageData['pin_hash'];

        await pinAuthService.clearPin();
        await pinAuthService.setupPin('222222');
        final hash2 = storageData['pin_hash'];

        expect(hash1, isNot(equals(hash2)));
      });
    });

    group('isPinSetUp', () {
      test('should return false when no PIN is set', () async {
        final result = await pinAuthService.isPinSetUp();

        expect(result, isFalse);
      });

      test('should return true when PIN is set', () async {
        await pinAuthService.setupPin('123456');

        final result = await pinAuthService.isPinSetUp();

        expect(result, isTrue);
      });

      test('should return false after clearing PIN', () async {
        await pinAuthService.setupPin('123456');
        await pinAuthService.clearPin();

        final result = await pinAuthService.isPinSetUp();

        expect(result, isFalse);
      });
    });

    group('clearPin', () {
      test('should remove stored PIN data', () async {
        await pinAuthService.setupPin('123456');
        expect(storageData.containsKey('pin_hash'), isTrue);

        await pinAuthService.clearPin();

        expect(storageData.containsKey('pin_hash'), isFalse);
        expect(storageData.containsKey('pin_salt'), isFalse);
      });
    });
  });
}

/// Mock implementation of SecureStorageService for testing
class _MockSecureStorageService extends SecureStorageService {
  final Map<String, String> _data;

  _MockSecureStorageService(this._data) : super();

  @override
  Future<void> write({required String key, required String value}) async {
    _data[key] = value;
  }

  @override
  Future<String?> read({required String key}) async {
    return _data[key];
  }

  @override
  Future<void> delete({required String key}) async {
    _data.remove(key);
  }

  @override
  Future<void> deleteAll() async {
    _data.clear();
  }

  @override
  Future<bool> containsKey({required String key}) async {
    return _data.containsKey(key);
  }

  @override
  Future<Map<String, String>> readAll() async {
    return Map.from(_data);
  }
}
