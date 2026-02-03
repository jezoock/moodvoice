import 'package:moodvoice_flutter/features/auth/domain/models/auth_method.dart';

export 'package:moodvoice_flutter/features/auth/domain/models/auth_method.dart';

/// Local user profile model
/// Per NFR8: Stored locally with AES-256 encryption via SQLCipher
class UserProfile {
  final String id;
  final AuthMethod authMethod;
  final DateTime createdAt;
  final DateTime? lastAuthAt;
  final int failedAttempts;
  final DateTime? lockedUntil;

  const UserProfile({
    required this.id,
    required this.authMethod,
    required this.createdAt,
    this.lastAuthAt,
    this.failedAttempts = 0,
    this.lockedUntil,
  });

  /// Check if account is currently locked out
  bool get isLockedOut {
    if (lockedUntil == null) return false;
    return DateTime.now().isBefore(lockedUntil!);
  }

  /// Get remaining lockout duration
  Duration? get remainingLockout {
    if (!isLockedOut) return null;
    return lockedUntil!.difference(DateTime.now());
  }

  /// Get remaining lockout in seconds (for display)
  int get lockoutRemainingSeconds {
    final remaining = remainingLockout;
    if (remaining == null) return 0;
    return remaining.inSeconds;
  }

  /// Maximum allowed failed attempts before lockout
  static const int maxFailedAttempts = 5;

  /// Lockout duration after max failed attempts
  static const Duration lockoutDuration = Duration(seconds: 30);

  /// Check if should trigger lockout
  bool get shouldLockout => failedAttempts >= maxFailedAttempts;

  UserProfile copyWith({
    String? id,
    AuthMethod? authMethod,
    DateTime? createdAt,
    DateTime? lastAuthAt,
    int? failedAttempts,
    DateTime? lockedUntil,
  }) {
    return UserProfile(
      id: id ?? this.id,
      authMethod: authMethod ?? this.authMethod,
      createdAt: createdAt ?? this.createdAt,
      lastAuthAt: lastAuthAt ?? this.lastAuthAt,
      failedAttempts: failedAttempts ?? this.failedAttempts,
      lockedUntil: lockedUntil ?? this.lockedUntil,
    );
  }
}
