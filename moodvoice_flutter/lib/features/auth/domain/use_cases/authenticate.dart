import 'package:moodvoice_flutter/features/auth/domain/models/auth_method.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/auth_state.dart';

/// Result of authentication attempt
sealed class AuthenticateResult {
  const AuthenticateResult();
}

class AuthenticateSuccess extends AuthenticateResult {
  final String sessionToken;
  final DateTime expiry;

  const AuthenticateSuccess({
    required this.sessionToken,
    required this.expiry,
  });
}

class AuthenticateFailure extends AuthenticateResult {
  final AuthError error;
  final int? remainingAttempts;
  final Duration? lockoutDuration;

  const AuthenticateFailure({
    required this.error,
    this.remainingAttempts,
    this.lockoutDuration,
  });
}

/// Use case for authenticating the user
/// AC #7: Returning user can use their previously configured method
abstract interface class Authenticate {
  /// Get the user's configured auth method
  Future<AuthMethod?> getConfiguredMethod();

  /// Authenticate with biometrics
  Future<AuthenticateResult> withBiometric();

  /// Authenticate with PIN
  /// [pin] - The 6-digit PIN
  Future<AuthenticateResult> withPin(String pin);
}
