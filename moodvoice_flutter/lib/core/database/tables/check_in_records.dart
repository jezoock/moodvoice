import 'package:drift/drift.dart';

/// Check-in records table for storing voice check-in results (Story 2.2, Task 6)
/// Per AC #5: Detected emotion result stored locally with encryption (NFR8)
/// Data is encrypted at rest via SQLCipher (configured in app_database.dart)
class CheckInRecords extends Table {
  /// Auto-incrementing primary key
  IntColumn get id => integer().autoIncrement()();

  /// Readiness score (1-10)
  IntColumn get readinessScore => integer()();

  /// Detected emotion label (e.g. 'calm', 'happy', 'sad')
  TextColumn get emotionDetected => text()();

  /// Processing type: 'edge' or 'cloud'
  TextColumn get processingType => text()();

  /// Recording duration in milliseconds
  IntColumn get durationMs => integer()();

  /// Timestamp of check-in (UTC)
  DateTimeColumn get timestamp => dateTime()();

  /// Coach response text
  TextColumn get coachResponse => text()();
}
