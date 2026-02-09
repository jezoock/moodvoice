import 'package:moodvoice_flutter/features/auth/domain/models/auth_method.dart';

/// Authentication status states
sealed class AuthStatus {
  const AuthStatus();
}

/// User has not set up authentication yet (first launch)
class AuthStatusUnauthenticated extends AuthStatus {
  const AuthStatusUnauthenticated();
}

/// Authentication is in progress
class AuthStatusAuthenticating extends AuthStatus {
  const AuthStatusAuthenticating();
}

/// User is authenticated with valid session
class AuthStatusAuthenticated extends AuthStatus {
  const AuthStatusAuthenticated({
    required this.userId,
    required this.method,
    required this.sessionExpiry,
  });
  final String userId;
  final AuthMethod method;
  final DateTime sessionExpiry;

  bool get isSessionValid => DateTime.now().isBefore(sessionExpiry);

  bool get isSessionNearExpiry {
    final fiveMinutesFromNow = DateTime.now().add(const Duration(minutes: 5));
    return sessionExpiry.isBefore(fiveMinutesFromNow);
  }
}

/// Authentication failed with error
class AuthStatusError extends AuthStatus {
  const AuthStatusError({
    required this.error,
    this.remainingAttempts,
    this.lockoutDuration,
  });
  final AuthError error;
  final int? remainingAttempts;
  final Duration? lockoutDuration;
}

/// Specific auth error types
enum AuthError {
  /// Incorrect PIN entered
  incorrectPin,

  /// Biometric authentication failed
  biometricFailed,

  /// Device does not support biometrics
  biometricNotAvailable,

  /// User has not enrolled biometrics on device
  biometricNotEnrolled,

  /// Device passcode not set (required for biometrics)
  passcodeNotSet,

  /// Too many failed attempts - locked out
  lockedOut,

  /// Session token expired
  sessionExpired,

  /// Unknown error
  unknown,
}

extension AuthErrorExtension on AuthError {
  String get userMessage {
    return switch (this) {
      AuthError.incorrectPin => 'Incorrect PIN',
      AuthError.biometricFailed => 'Biometric authentication failed',
      AuthError.biometricNotAvailable =>
        'Biometric authentication is not available on this device',
      AuthError.biometricNotEnrolled =>
        'Please set up biometrics in your device settings first',
      AuthError.passcodeNotSet =>
        'Please set up a device passcode to use biometrics',
      AuthError.lockedOut => 'Too many failed attempts. Please wait.',
      AuthError.sessionExpired =>
        'Your session has expired. Please sign in again.',
      AuthError.unknown => 'An error occurred. Please try again.',
    };
  }
}
