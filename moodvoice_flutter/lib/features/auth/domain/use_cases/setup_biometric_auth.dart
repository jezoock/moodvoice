import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart';

/// Result of biometric setup attempt
sealed class SetupBiometricResult {
  const SetupBiometricResult();
}

class SetupBiometricSuccess extends SetupBiometricResult {
  const SetupBiometricSuccess(this.profile);
  final UserProfile profile;
}

class SetupBiometricNotAvailable extends SetupBiometricResult {
  const SetupBiometricNotAvailable();
}

class SetupBiometricNotEnrolled extends SetupBiometricResult {
  const SetupBiometricNotEnrolled();
}

class SetupBiometricPasscodeNotSet extends SetupBiometricResult {
  const SetupBiometricPasscodeNotSet();
}

class SetupBiometricFailure extends SetupBiometricResult {
  const SetupBiometricFailure(this.message);
  final String message;
}

/// Use case for setting up biometric authentication
/// AC #1: User can configure biometric authentication
abstract interface class SetupBiometricAuth {
  /// Check if device supports biometrics
  Future<bool> isBiometricAvailable();

  /// Get list of available biometric types
  Future<List<BiometricType>> getAvailableBiometrics();

  /// Setup biometric authentication for the user
  Future<SetupBiometricResult> execute();
}

/// Types of biometric authentication available
enum BiometricType {
  faceId,
  touchId,
  fingerprint,
  iris,
}

extension BiometricTypeExtension on BiometricType {
  String get displayName {
    return switch (this) {
      BiometricType.faceId => 'Face ID',
      BiometricType.touchId => 'Touch ID',
      BiometricType.fingerprint => 'Fingerprint',
      BiometricType.iris => 'Iris',
    };
  }
}
