import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';
import 'package:uuid/uuid.dart';

/// Service for managing authentication session tokens
/// AC #3: Authentication tokens are short-lived (max 1 hour)
/// NFR12: Short-lived tokens (max 1 hour)
class SessionService {
  SessionService({
    required SecureStorageService secureStorage,
    Uuid? uuid,
  })  : _secureStorage = secureStorage,
        _uuid = uuid ?? const Uuid();
  final SecureStorageService _secureStorage;
  final Uuid _uuid;

  /// Token lifetime in minutes (NFR12: max 1 hour)
  static const int tokenLifetimeMinutes = 60;

  /// Refresh threshold - refresh if less than this many minutes remaining
  static const int refreshThresholdMinutes = 5;

  /// Create a new session token after successful authentication
  /// Returns the session token for internal use
  Future<String> createSession() async {
    final token = _uuid.v4();
    final expiry = DateTime.now().add(
      const Duration(minutes: tokenLifetimeMinutes),
    );

    await _secureStorage.write(
      key: SecureStorageKeys.sessionToken,
      value: token,
    );
    await _secureStorage.write(
      key: SecureStorageKeys.sessionExpiry,
      value: expiry.toIso8601String(),
    );

    return token;
  }

  /// Check if there is a valid (non-expired) session
  Future<SessionStatus> getSessionStatus() async {
    final token =
        await _secureStorage.read(key: SecureStorageKeys.sessionToken);
    final expiryStr =
        await _secureStorage.read(key: SecureStorageKeys.sessionExpiry);

    if (token == null || expiryStr == null) {
      return const SessionStatus.noSession();
    }

    final expiry = DateTime.tryParse(expiryStr);
    if (expiry == null) {
      // Invalid expiry format - treat as expired
      await clearSession();
      return const SessionStatus.expired();
    }

    final now = DateTime.now();

    if (now.isAfter(expiry)) {
      // Token has expired
      await clearSession();
      return const SessionStatus.expired();
    }

    final remainingMinutes = expiry.difference(now).inMinutes;

    if (remainingMinutes <= refreshThresholdMinutes) {
      return SessionStatus.nearExpiry(remainingMinutes);
    }

    return SessionStatus.valid(remainingMinutes);
  }

  /// Extend the session if it's near expiry
  /// Returns true if session was extended, false otherwise
  Future<bool> extendSessionIfNeeded() async {
    final status = await getSessionStatus();

    return switch (status) {
      SessionStatusNearExpiry() => await _extendSession(),
      _ => false,
    };
  }

  /// Force extend the current session (if one exists)
  Future<bool> _extendSession() async {
    final token =
        await _secureStorage.read(key: SecureStorageKeys.sessionToken);
    if (token == null) return false;

    final newExpiry = DateTime.now().add(
      const Duration(minutes: tokenLifetimeMinutes),
    );

    await _secureStorage.write(
      key: SecureStorageKeys.sessionExpiry,
      value: newExpiry.toIso8601String(),
    );

    return true;
  }

  /// Clear the current session (sign out)
  Future<void> clearSession() async {
    await _secureStorage.delete(key: SecureStorageKeys.sessionToken);
    await _secureStorage.delete(key: SecureStorageKeys.sessionExpiry);
  }

  /// Check if a session exists (regardless of validity)
  Future<bool> hasSession() async {
    final token =
        await _secureStorage.read(key: SecureStorageKeys.sessionToken);
    return token != null;
  }

  /// Get the current session token (for future server auth integration)
  Future<String?> getSessionToken() async {
    return _secureStorage.read(key: SecureStorageKeys.sessionToken);
  }

  /// Get session expiry time
  Future<DateTime?> getSessionExpiry() async {
    final expiryStr =
        await _secureStorage.read(key: SecureStorageKeys.sessionExpiry);
    if (expiryStr == null) return null;
    return DateTime.tryParse(expiryStr);
  }
}

/// Status of the current session
sealed class SessionStatus {
  const SessionStatus();

  const factory SessionStatus.valid(int minutesRemaining) = SessionStatusValid;
  const factory SessionStatus.nearExpiry(int minutesRemaining) =
      SessionStatusNearExpiry;
  const factory SessionStatus.expired() = SessionStatusExpired;
  const factory SessionStatus.noSession() = SessionStatusNoSession;

  /// Whether the session is valid for use
  bool get isValid => switch (this) {
        SessionStatusValid() || SessionStatusNearExpiry() => true,
        _ => false,
      };

  /// Whether re-authentication is required
  bool get requiresReauth => switch (this) {
        SessionStatusExpired() || SessionStatusNoSession() => true,
        _ => false,
      };
}

class SessionStatusValid extends SessionStatus {
  const SessionStatusValid(this.minutesRemaining);
  final int minutesRemaining;
}

class SessionStatusNearExpiry extends SessionStatus {
  const SessionStatusNearExpiry(this.minutesRemaining);
  final int minutesRemaining;
}

class SessionStatusExpired extends SessionStatus {
  const SessionStatusExpired();
}

class SessionStatusNoSession extends SessionStatus {
  const SessionStatusNoSession();
}
