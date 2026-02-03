import 'package:drift/drift.dart';

/// User profile table for local authentication data
/// AC #4: User profile stored locally with encryption (via SQLCipher)
/// Per architecture.md: Drift with SQLCipher for encrypted local storage
class UserProfiles extends Table {
  /// Unique user ID (UUID v4)
  TextColumn get id => text()();

  /// Authentication method: 'biometric' or 'pin'
  TextColumn get authMethod => text()();

  /// Profile creation timestamp
  DateTimeColumn get createdAt => dateTime()();

  /// Last successful authentication timestamp
  DateTimeColumn get lastAuthAt => dateTime().nullable()();

  /// Number of consecutive failed authentication attempts
  IntColumn get failedAttempts => integer().withDefault(const Constant(0))();

  /// Lockout end timestamp (null if not locked out)
  DateTimeColumn get lockedUntil => dateTime().nullable()();

  @override
  Set<Column> get primaryKey => {id};
}
