/// Authentication method options
/// Per NFR11: Biometric or PIN authentication (no passwords)
enum AuthMethod {
  /// Biometric authentication (Face ID, Touch ID, fingerprint)
  biometric,

  /// 6-digit PIN authentication
  pin,
}

extension AuthMethodExtension on AuthMethod {
  String get displayName {
    return switch (this) {
      AuthMethod.biometric => 'Biometrics',
      AuthMethod.pin => 'PIN',
    };
  }

  String get description {
    return switch (this) {
      AuthMethod.biometric => 'Use Face ID, Touch ID, or fingerprint',
      AuthMethod.pin => 'Use a 6-digit PIN',
    };
  }
}
