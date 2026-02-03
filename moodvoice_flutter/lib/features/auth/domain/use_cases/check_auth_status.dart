import 'package:moodvoice_flutter/features/auth/domain/models/auth_state.dart';

/// Use case for checking current authentication status
/// Used on app startup and resume to determine navigation
abstract interface class CheckAuthStatus {
  /// Check if user has set up authentication
  Future<bool> hasAuthSetup();

  /// Check if user has a valid session
  Future<bool> hasValidSession();

  /// Get current authentication status
  Future<AuthStatus> execute();

  /// Refresh session if near expiry
  /// Per AC #3: Tokens are short-lived (max 1 hour)
  Future<void> refreshSessionIfNeeded();
}
