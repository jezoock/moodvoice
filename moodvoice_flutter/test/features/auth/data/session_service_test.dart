import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';
import 'package:moodvoice_flutter/features/auth/data/session_service.dart';
import 'package:uuid/uuid.dart';

/// Unit tests for SessionService
/// Task 11.2: Session token management tests
void main() {
  late SessionService sessionService;
  late _MockSecureStorageService mockSecureStorage;
  late Map<String, String> storageData;

  setUp(() {
    storageData = {};
    mockSecureStorage = _MockSecureStorageService(storageData);
    sessionService = SessionService(
      secureStorage: mockSecureStorage,
      uuid: const Uuid(),
    );
  });

  group('SessionService', () {
    group('createSession', () {
      test('should create a valid session token', () async {
        final token = await sessionService.createSession();

        expect(token, isNotEmpty);
        expect(storageData.containsKey('session_token'), isTrue);
        expect(storageData.containsKey('session_expiry'), isTrue);
      });

      test('should create session with expiry in the future', () async {
        await sessionService.createSession();

        final expiryStr = storageData['session_expiry'];
        expect(expiryStr, isNotNull);

        final expiry = DateTime.parse(expiryStr!);
        expect(expiry.isAfter(DateTime.now()), isTrue);
      });

      test('should create session with 1 hour expiry', () async {
        final before = DateTime.now();
        await sessionService.createSession();
        final after = DateTime.now();

        final expiryStr = storageData['session_expiry'];
        final expiry = DateTime.parse(expiryStr!);

        // Expiry should be roughly 60 minutes from now
        final expectedMin = before.add(const Duration(minutes: 59));
        final expectedMax = after.add(const Duration(minutes: 61));

        expect(expiry.isAfter(expectedMin), isTrue);
        expect(expiry.isBefore(expectedMax), isTrue);
      });
    });

    group('getSessionStatus', () {
      test('should return noSession when no session exists', () async {
        final status = await sessionService.getSessionStatus();

        expect(status, isA<SessionStatusNoSession>());
        expect(status.isValid, isFalse);
        expect(status.requiresReauth, isTrue);
      });

      test('should return valid for fresh session', () async {
        await sessionService.createSession();

        final status = await sessionService.getSessionStatus();

        expect(status, isA<SessionStatusValid>());
        expect(status.isValid, isTrue);
        expect(status.requiresReauth, isFalse);
      });

      test('should return nearExpiry for session close to expiry', () async {
        // Create a session that expires in 3 minutes
        final token = const Uuid().v4();
        final expiry = DateTime.now().add(const Duration(minutes: 3));

        storageData['session_token'] = token;
        storageData['session_expiry'] = expiry.toIso8601String();

        final status = await sessionService.getSessionStatus();

        expect(status, isA<SessionStatusNearExpiry>());
        expect(status.isValid, isTrue);
        expect(status.requiresReauth, isFalse);
        expect(
          (status as SessionStatusNearExpiry).minutesRemaining,
          lessThanOrEqualTo(3),
        );
      });

      test('should return expired for expired session', () async {
        // Create an expired session
        final token = const Uuid().v4();
        final expiry = DateTime.now().subtract(const Duration(minutes: 5));

        storageData['session_token'] = token;
        storageData['session_expiry'] = expiry.toIso8601String();

        final status = await sessionService.getSessionStatus();

        expect(status, isA<SessionStatusExpired>());
        expect(status.isValid, isFalse);
        expect(status.requiresReauth, isTrue);
      });

      test('should clear storage on expired session', () async {
        // Create an expired session
        final token = const Uuid().v4();
        final expiry = DateTime.now().subtract(const Duration(minutes: 5));

        storageData['session_token'] = token;
        storageData['session_expiry'] = expiry.toIso8601String();

        await sessionService.getSessionStatus();

        expect(storageData.containsKey('session_token'), isFalse);
        expect(storageData.containsKey('session_expiry'), isFalse);
      });
    });

    group('extendSessionIfNeeded', () {
      test('should extend session when near expiry', () async {
        // Create a session that expires in 3 minutes
        final token = const Uuid().v4();
        final expiry = DateTime.now().add(const Duration(minutes: 3));

        storageData['session_token'] = token;
        storageData['session_expiry'] = expiry.toIso8601String();

        final extended = await sessionService.extendSessionIfNeeded();

        expect(extended, isTrue);

        // Check new expiry is further in the future
        final newExpiryStr = storageData['session_expiry'];
        final newExpiry = DateTime.parse(newExpiryStr!);
        expect(newExpiry.isAfter(expiry), isTrue);
      });

      test('should not extend session when not near expiry', () async {
        await sessionService.createSession();
        final originalExpiry = storageData['session_expiry'];

        final extended = await sessionService.extendSessionIfNeeded();

        expect(extended, isFalse);
        expect(storageData['session_expiry'], equals(originalExpiry));
      });

      test('should not extend when no session exists', () async {
        final extended = await sessionService.extendSessionIfNeeded();

        expect(extended, isFalse);
      });
    });

    group('clearSession', () {
      test('should clear all session data', () async {
        await sessionService.createSession();
        expect(storageData.containsKey('session_token'), isTrue);

        await sessionService.clearSession();

        expect(storageData.containsKey('session_token'), isFalse);
        expect(storageData.containsKey('session_expiry'), isFalse);
      });

      test('should handle clearing non-existent session', () async {
        // Should not throw
        await sessionService.clearSession();

        expect(storageData.containsKey('session_token'), isFalse);
      });
    });

    group('hasSession', () {
      test('should return false when no session', () async {
        final has = await sessionService.hasSession();

        expect(has, isFalse);
      });

      test('should return true when session exists', () async {
        await sessionService.createSession();

        final has = await sessionService.hasSession();

        expect(has, isTrue);
      });

      test('should return true even for expired session', () async {
        // hasSession checks existence, not validity
        final token = const Uuid().v4();
        final expiry = DateTime.now().subtract(const Duration(minutes: 5));

        storageData['session_token'] = token;
        storageData['session_expiry'] = expiry.toIso8601String();

        final has = await sessionService.hasSession();

        expect(has, isTrue);
      });
    });

    group('getSessionToken', () {
      test('should return null when no session', () async {
        final token = await sessionService.getSessionToken();

        expect(token, isNull);
      });

      test('should return token when session exists', () async {
        await sessionService.createSession();

        final token = await sessionService.getSessionToken();

        expect(token, isNotNull);
        expect(token, equals(storageData['session_token']));
      });
    });

    group('getSessionExpiry', () {
      test('should return null when no session', () async {
        final expiry = await sessionService.getSessionExpiry();

        expect(expiry, isNull);
      });

      test('should return expiry when session exists', () async {
        await sessionService.createSession();

        final expiry = await sessionService.getSessionExpiry();

        expect(expiry, isNotNull);
        expect(expiry!.isAfter(DateTime.now()), isTrue);
      });
    });
  });
}

/// Mock implementation of SecureStorageService for testing
class _MockSecureStorageService extends SecureStorageService {
  _MockSecureStorageService(this._data) : super();
  final Map<String, String> _data;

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
