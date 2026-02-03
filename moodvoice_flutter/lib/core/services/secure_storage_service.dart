import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Secure storage service wrapper around flutter_secure_storage
/// Per NFR8: AES-256 encryption at rest
/// Per AC #4: User profile stored locally with encryption
class SecureStorageService {
  final FlutterSecureStorage _storage;

  SecureStorageService({FlutterSecureStorage? storage})
      : _storage = storage ?? _createStorage();

  /// Create platform-specific secure storage options
  static FlutterSecureStorage _createStorage() {
    // iOS: Uses Keychain with kSecAttrAccessibleWhenUnlockedThisDeviceOnly
    // Android: Uses EncryptedSharedPreferences (API 23+) or encrypted file (older)
    const iOSOptions = IOSOptions(
      accessibility: KeychainAccessibility.first_unlock_this_device,
      accountName: 'MoodVoiceSecureStorage',
    );

    const androidOptions = AndroidOptions(
      encryptedSharedPreferences: true,
      sharedPreferencesName: 'moodvoice_secure_prefs',
      preferencesKeyPrefix: 'mv_',
    );

    return const FlutterSecureStorage(
      iOptions: iOSOptions,
      aOptions: androidOptions,
    );
  }

  /// Write a value to secure storage
  Future<void> write({required String key, required String value}) async {
    await _storage.write(key: key, value: value);
  }

  /// Read a value from secure storage
  Future<String?> read({required String key}) async {
    return _storage.read(key: key);
  }

  /// Delete a value from secure storage
  Future<void> delete({required String key}) async {
    await _storage.delete(key: key);
  }

  /// Delete all values from secure storage
  Future<void> deleteAll() async {
    await _storage.deleteAll();
  }

  /// Check if a key exists in secure storage
  Future<bool> containsKey({required String key}) async {
    return _storage.containsKey(key: key);
  }

  /// Read all key-value pairs from secure storage
  Future<Map<String, String>> readAll() async {
    return _storage.readAll();
  }
}

/// Keys used in secure storage
abstract final class SecureStorageKeys {
  /// Authentication method preference ('biometric' or 'pin')
  static const String authMethod = 'auth_method';

  /// Hashed PIN (Argon2 hash, never plaintext)
  static const String pinHash = 'pin_hash';

  /// PIN salt for hashing
  static const String pinSalt = 'pin_salt';

  /// Current session token
  static const String sessionToken = 'session_token';

  /// Session token expiry timestamp (ISO 8601)
  static const String sessionExpiry = 'session_expiry';

  /// User ID for the local profile
  static const String userId = 'user_id';
}
