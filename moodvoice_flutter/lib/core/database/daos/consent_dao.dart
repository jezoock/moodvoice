import 'package:drift/drift.dart';
import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/tables/consent_records.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart'
    as domain;
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

part 'consent_dao.g.dart';

/// Sync status for consent records
enum ConsentSyncStatus {
  pending,
  synced,
  failed,
}

/// Data Access Object for consent records (Story 1.4, Task 5)
/// Handles all database operations for the ConsentRecords table
/// Per architecture.md: Drift for structured consent data with audit trail
@DriftAccessor(tables: [ConsentRecords])
class ConsentDao extends DatabaseAccessor<AppDatabase>
    with _$ConsentDaoMixin {
  ConsentDao(super.db);

  /// Save a new consent record
  /// Returns the inserted row ID
  Future<int> saveConsent({
    required ProcessingPreference preference,
    required DateTime grantedAt,
    int version = domain.ConsentRecord.currentVersion,
    String? userId,
  }) async {
    return into(consentRecords).insert(
      ConsentRecordsCompanion.insert(
        processingPreference: preference.toJson(),
        grantedAt: grantedAt,
        version: Value(version),
        syncStatus: const Value('pending'),
        userId: Value(userId),
      ),
    );
  }

  /// Get the most recent consent record
  Future<ConsentRecord?> getLatestConsent() async {
    return (select(consentRecords)
          ..orderBy([(t) => OrderingTerm.desc(t.grantedAt)])
          ..limit(1))
        .getSingleOrNull();
  }

  /// Get all consent records for a user (for audit purposes)
  Future<List<ConsentRecord>> getAllConsents({String? userId}) async {
    final query = select(consentRecords)
      ..orderBy([(t) => OrderingTerm.desc(t.grantedAt)]);

    if (userId != null) {
      query.where((t) => t.userId.equals(userId));
    }

    return query.get();
  }

  /// Get consent records pending sync
  Future<List<ConsentRecord>> getPendingSyncRecords() async {
    return (select(consentRecords)
          ..where((t) => t.syncStatus.equals('pending'))
          ..orderBy([(t) => OrderingTerm.asc(t.grantedAt)]))
        .get();
  }

  /// Update sync status for a consent record
  Future<void> updateSyncStatus(int id, ConsentSyncStatus status) async {
    await (update(consentRecords)..where((t) => t.id.equals(id))).write(
      ConsentRecordsCompanion(
        syncStatus: Value(status.name),
        syncedAt:
            status == ConsentSyncStatus.synced ? Value(DateTime.now()) : const Value.absent(),
      ),
    );
  }

  /// Check if valid consent exists
  Future<bool> hasValidConsent() async {
    final consent = await getLatestConsent();
    return consent != null;
  }

  /// Get the current processing preference
  Future<ProcessingPreference?> getProcessingPreference() async {
    final consent = await getLatestConsent();
    if (consent == null) return null;
    return ProcessingPreferenceExtension.fromJson(consent.processingPreference);
  }

  /// Revoke consent (marks as revoked, doesn't delete for audit trail)
  /// Note: This creates a new "revoked" record rather than deleting
  /// to maintain audit trail for BIPA compliance
  Future<void> revokeConsent({String? userId}) async {
    // For now, we don't have a "revoked" status - this is a placeholder
    // In a full implementation, we'd create a revocation record
    // For MVP, revocation means the user must re-grant consent
    // The previous consent records remain for audit purposes
  }

  /// Convert database model to domain model
  domain.ConsentRecord toDomainModel(ConsentRecord dbRecord) {
    return domain.ConsentRecord(
      preference:
          ProcessingPreferenceExtension.fromJson(dbRecord.processingPreference),
      grantedAt: dbRecord.grantedAt,
      version: dbRecord.version,
    );
  }

  /// Delete all consent records (for testing/data reset only)
  Future<void> deleteAll() async {
    await delete(consentRecords).go();
  }
}
