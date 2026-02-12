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

  /// JSON-encoded list of secondary emotion labels (Story 2.4, nullable for migration)
  TextColumn get secondaryEmotions => text().nullable()();

  /// Emotional intensity: 'mild', 'moderate', or 'strong' (Story 2.4, nullable for migration)
  TextColumn get intensity => text().nullable()();

  /// Primary emotion confidence 0.0-1.0 (Story 2.4, nullable for migration)
  RealColumn get confidence => real().nullable()();

  /// User-confirmed or corrected emotion (Story 2.5, nullable — null if skipped)
  TextColumn get confirmedEmotion => text().nullable()();

  /// Whether the user explicitly confirmed the detection (Story 2.5, nullable for migration)
  BoolColumn get isConfirmed => boolean().nullable()();

  /// Whether the user changed the detected emotion (Story 2.5, nullable for migration)
  BoolColumn get wasCorrected => boolean().nullable()();

  /// Optional text note from user, max 200 chars (Story 2.5, nullable)
  TextColumn get userNotes => text().nullable()();

  /// Tone level: 'standard', 'neutral', or 'clinical' (Story 2.7, nullable for migration)
  TextColumn get toneLevel => text().nullable()();
}
