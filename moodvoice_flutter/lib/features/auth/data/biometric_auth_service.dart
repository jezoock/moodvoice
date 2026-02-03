import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart' as local_auth;
import 'package:local_auth/error_codes.dart' as auth_error;
import 'package:moodvoice_flutter/features/auth/domain/use_cases/setup_biometric_auth.dart';

/// Service for biometric authentication
/// AC #1: User can configure biometric authentication (Face ID/Touch ID/fingerprint)
/// AC #7: Returning user can use their previously configured method
class BiometricAuthService {
  final local_auth.LocalAuthentication _localAuth;

  BiometricAuthService({local_auth.LocalAuthentication? localAuth})
      : _localAuth = localAuth ?? local_auth.LocalAuthentication();

  /// Check if device supports any biometric authentication
  Future<bool> canCheckBiometrics() async {
    try {
      return await _localAuth.canCheckBiometrics;
    } on PlatformException {
      return false;
    }
  }

  /// Check if device is supported for local auth
  Future<bool> isDeviceSupported() async {
    try {
      return await _localAuth.isDeviceSupported();
    } on PlatformException {
      return false;
    }
  }

  /// Get list of available biometric types on this device
  Future<List<BiometricType>> getAvailableBiometrics() async {
    try {
      final available = await _localAuth.getAvailableBiometrics();
      return available.map(_mapBiometricType).toList();
    } on PlatformException {
      return [];
    }
  }

  /// Map local_auth BiometricType to our domain BiometricType
  BiometricType _mapBiometricType(local_auth.BiometricType type) {
    return switch (type) {
      local_auth.BiometricType.face => BiometricType.faceId,
      local_auth.BiometricType.fingerprint => BiometricType.fingerprint,
      local_auth.BiometricType.iris => BiometricType.iris,
      local_auth.BiometricType.strong => BiometricType.fingerprint,
      local_auth.BiometricType.weak => BiometricType.fingerprint,
    };
  }

  /// Authenticate using biometrics
  /// Returns [BiometricAuthResult] indicating success or specific failure reason
  Future<BiometricAuthResult> authenticate({
    String reason = 'Authenticate to access MoodVoice',
  }) async {
    try {
      // Check if biometrics are available
      final canCheck = await canCheckBiometrics();
      final isSupported = await isDeviceSupported();

      if (!canCheck || !isSupported) {
        return const BiometricAuthResult.notAvailable();
      }

      // Get available biometrics to check enrollment
      final available = await _localAuth.getAvailableBiometrics();
      if (available.isEmpty) {
        return const BiometricAuthResult.notEnrolled();
      }

      // Attempt authentication
      final didAuthenticate = await _localAuth.authenticate(
        localizedReason: reason,
        options: const local_auth.AuthenticationOptions(
          stickyAuth: true,
          biometricOnly: true,
        ),
      );

      if (didAuthenticate) {
        return const BiometricAuthResult.success();
      } else {
        return const BiometricAuthResult.failed();
      }
    } on PlatformException catch (e) {
      return _handlePlatformException(e);
    }
  }

  /// Handle platform-specific exceptions
  BiometricAuthResult _handlePlatformException(PlatformException e) {
    return switch (e.code) {
      auth_error.notAvailable => const BiometricAuthResult.notAvailable(),
      auth_error.notEnrolled => const BiometricAuthResult.notEnrolled(),
      auth_error.passcodeNotSet => const BiometricAuthResult.passcodeNotSet(),
      auth_error.lockedOut ||
      auth_error.permanentlyLockedOut =>
        const BiometricAuthResult.lockedOut(),
      _ => BiometricAuthResult.error(e.message ?? 'Unknown error'),
    };
  }

  /// Cancel any ongoing authentication
  Future<bool> cancelAuthentication() async {
    return _localAuth.stopAuthentication();
  }
}

/// Result of biometric authentication attempt
sealed class BiometricAuthResult {
  const BiometricAuthResult();

  const factory BiometricAuthResult.success() = BiometricAuthSuccess;
  const factory BiometricAuthResult.failed() = BiometricAuthFailed;
  const factory BiometricAuthResult.notAvailable() = BiometricAuthNotAvailable;
  const factory BiometricAuthResult.notEnrolled() = BiometricAuthNotEnrolled;
  const factory BiometricAuthResult.passcodeNotSet() =
      BiometricAuthPasscodeNotSet;
  const factory BiometricAuthResult.lockedOut() = BiometricAuthLockedOut;
  const factory BiometricAuthResult.error(String message) = BiometricAuthError;
}

class BiometricAuthSuccess extends BiometricAuthResult {
  const BiometricAuthSuccess();
}

class BiometricAuthFailed extends BiometricAuthResult {
  const BiometricAuthFailed();
}

class BiometricAuthNotAvailable extends BiometricAuthResult {
  const BiometricAuthNotAvailable();
}

class BiometricAuthNotEnrolled extends BiometricAuthResult {
  const BiometricAuthNotEnrolled();
}

class BiometricAuthPasscodeNotSet extends BiometricAuthResult {
  const BiometricAuthPasscodeNotSet();
}

class BiometricAuthLockedOut extends BiometricAuthResult {
  const BiometricAuthLockedOut();
}

class BiometricAuthError extends BiometricAuthResult {
  final String message;
  const BiometricAuthError(this.message);
}
