import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';
import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart';

/// Service for PIN-based authentication
/// AC #2: User can alternatively set up a 6-digit PIN
/// AC #7: Returning user can use their previously configured method
class PinAuthService {
  final SecureStorageService _secureStorage;

  /// Argon2id configuration per OWASP recommendations for mobile
  /// Using memory-constrained parameters suitable for mobile devices
  final Argon2id _argon2 = Argon2id(
    memory: 65536, // 64 MB
    parallelism: 4,
    iterations: 3,
    hashLength: 32,
  );

  PinAuthService({required SecureStorageService secureStorage})
      : _secureStorage = secureStorage;

  /// Set up a new PIN for the user
  /// Hashes the PIN and stores it securely
  Future<PinSetupResult> setupPin(String pin) async {
    // Validate PIN format
    if (!_isValidPin(pin)) {
      return const PinSetupResult.invalidFormat();
    }

    try {
      // Generate a random salt
      final salt = _generateSalt();

      // Hash the PIN with Argon2id
      final hash = await _hashPin(pin, salt);

      // Store the hash and salt in secure storage
      await _secureStorage.write(
        key: SecureStorageKeys.pinHash,
        value: base64Encode(hash),
      );
      await _secureStorage.write(
        key: SecureStorageKeys.pinSalt,
        value: base64Encode(salt),
      );

      return const PinSetupResult.success();
    } catch (e) {
      return PinSetupResult.error(e.toString());
    }
  }

  /// Verify an entered PIN against the stored hash
  /// Returns success/failure and handles rate limiting via UserProfile
  Future<PinVerifyResult> verifyPin(String pin, UserProfile profile) async {
    // Check if user is locked out
    if (profile.isLockedOut) {
      final remaining = profile.lockoutRemainingSeconds;
      return PinVerifyResult.lockedOut(remaining);
    }

    // Validate PIN format
    if (!_isValidPin(pin)) {
      return const PinVerifyResult.invalidFormat();
    }

    try {
      // Retrieve stored hash and salt
      final storedHashBase64 =
          await _secureStorage.read(key: SecureStorageKeys.pinHash);
      final storedSaltBase64 =
          await _secureStorage.read(key: SecureStorageKeys.pinSalt);

      if (storedHashBase64 == null || storedSaltBase64 == null) {
        return const PinVerifyResult.notSetUp();
      }

      final storedHash = base64Decode(storedHashBase64);
      final storedSalt = base64Decode(storedSaltBase64);

      // Hash the entered PIN with the same salt
      final enteredHash = await _hashPin(pin, storedSalt);

      // Constant-time comparison to prevent timing attacks
      if (_secureCompare(storedHash, enteredHash)) {
        return const PinVerifyResult.success();
      } else {
        final attemptsRemaining =
            UserProfile.maxFailedAttempts - (profile.failedAttempts + 1);
        return PinVerifyResult.incorrectPin(attemptsRemaining);
      }
    } catch (e) {
      return PinVerifyResult.error(e.toString());
    }
  }

  /// Check if a PIN is already set up
  Future<bool> isPinSetUp() async {
    final hash = await _secureStorage.read(key: SecureStorageKeys.pinHash);
    return hash != null;
  }

  /// Clear the stored PIN (for re-setup or data reset)
  Future<void> clearPin() async {
    await _secureStorage.delete(key: SecureStorageKeys.pinHash);
    await _secureStorage.delete(key: SecureStorageKeys.pinSalt);
  }

  /// Validate PIN format: exactly 6 digits
  bool _isValidPin(String pin) {
    return pin.length == 6 && RegExp(r'^\d{6}$').hasMatch(pin);
  }

  /// Generate a cryptographically secure random salt
  Uint8List _generateSalt() {
    // Use Argon2's recommended salt length (16 bytes)
    final random = Random.secure();
    return Uint8List.fromList(
      List.generate(16, (_) => random.nextInt(256)),
    );
  }

  /// Hash a PIN using Argon2id
  Future<Uint8List> _hashPin(String pin, Uint8List salt) async {
    final secretKey = SecretKey(utf8.encode(pin));

    final result = await _argon2.deriveKey(
      secretKey: secretKey,
      nonce: salt,
    );

    return Uint8List.fromList(await result.extractBytes());
  }

  /// Constant-time comparison to prevent timing attacks
  bool _secureCompare(Uint8List a, Uint8List b) {
    if (a.length != b.length) return false;

    var result = 0;
    for (var i = 0; i < a.length; i++) {
      result |= a[i] ^ b[i];
    }
    return result == 0;
  }
}

/// Result of PIN setup attempt
sealed class PinSetupResult {
  const PinSetupResult();

  const factory PinSetupResult.success() = PinSetupSuccess;
  const factory PinSetupResult.invalidFormat() = PinSetupInvalidFormat;
  const factory PinSetupResult.error(String message) = PinSetupError;
}

class PinSetupSuccess extends PinSetupResult {
  const PinSetupSuccess();
}

class PinSetupInvalidFormat extends PinSetupResult {
  const PinSetupInvalidFormat();
}

class PinSetupError extends PinSetupResult {
  final String message;
  const PinSetupError(this.message);
}

/// Result of PIN verification attempt
sealed class PinVerifyResult {
  const PinVerifyResult();

  const factory PinVerifyResult.success() = PinVerifySuccess;
  const factory PinVerifyResult.incorrectPin(int attemptsRemaining) =
      PinVerifyIncorrect;
  const factory PinVerifyResult.invalidFormat() = PinVerifyInvalidFormat;
  const factory PinVerifyResult.notSetUp() = PinVerifyNotSetUp;
  const factory PinVerifyResult.lockedOut(int secondsRemaining) =
      PinVerifyLockedOut;
  const factory PinVerifyResult.error(String message) = PinVerifyError;
}

class PinVerifySuccess extends PinVerifyResult {
  const PinVerifySuccess();
}

class PinVerifyIncorrect extends PinVerifyResult {
  final int attemptsRemaining;
  const PinVerifyIncorrect(this.attemptsRemaining);
}

class PinVerifyInvalidFormat extends PinVerifyResult {
  const PinVerifyInvalidFormat();
}

class PinVerifyNotSetUp extends PinVerifyResult {
  const PinVerifyNotSetUp();
}

class PinVerifyLockedOut extends PinVerifyResult {
  final int secondsRemaining;
  const PinVerifyLockedOut(this.secondsRemaining);
}

class PinVerifyError extends PinVerifyResult {
  final String message;
  const PinVerifyError(this.message);
}
