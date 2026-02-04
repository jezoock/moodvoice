import 'package:drift/drift.dart';

/// Consent records table for BIPA compliance audit trail (Story 1.4, Task 5)
/// Per architecture.md: Consent records with timestamp for compliance audits
/// Per AC #5: Consent choice stored locally AND synced to server (dual storage)
/// Per AC #7: Consent timestamp recorded in UTC for compliance
class ConsentRecords extends Table {
  /// Auto-incrementing ID for this consent record
  IntColumn get id => integer().autoIncrement()();

  /// Processing preference: 'edge' or 'cloud'
  TextColumn get processingPreference => text()();

  /// Timestamp when consent was granted (UTC)
  DateTimeColumn get grantedAt => dateTime()();

  /// Consent record version (for schema migrations)
  IntColumn get version => integer().withDefault(const Constant(1))();

  /// Sync status: 'pending', 'synced', 'failed'
  /// Used for server sync queue (dual storage pattern)
  TextColumn get syncStatus => text().withDefault(const Constant('pending'))();

  /// User ID (optional, for future multi-user support)
  TextColumn get userId => text().nullable()();

  /// Timestamp when record was synced to server (null if not synced)
  DateTimeColumn get syncedAt => dateTime().nullable()();
}
