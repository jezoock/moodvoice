import 'package:intl/intl.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

/// Record of user's biometric consent (Story 1.4)
/// Per FR33: Explicit consent for voice data processing
/// Per NFR43: BIPA-compliant consent with timestamp
class ConsentRecord {
  const ConsentRecord({
    required this.preference,
    required this.grantedAt,
    this.version = currentVersion,
  });

  /// Create a new consent record with current UTC time
  factory ConsentRecord.now({
    required ProcessingPreference preference,
  }) {
    return ConsentRecord(
      preference: preference,
      grantedAt: DateTime.now().toUtc(),
      version: currentVersion,
    );
  }

  /// Deserialize from JSON map
  factory ConsentRecord.fromJson(Map<String, dynamic> json) {
    return ConsentRecord(
      preference:
          ProcessingPreferenceExtension.fromJson(json['preference'] as String),
      grantedAt: DateTime.parse(json['grantedAt'] as String),
      version: json['version'] as int,
    );
  }

  /// Current consent version for schema migrations
  static const int currentVersion = 1;

  /// User's chosen processing preference (edge or cloud)
  final ProcessingPreference preference;

  /// UTC timestamp when consent was granted
  /// Per architecture: Store timestamps in UTC, convert to local in presentation
  final DateTime grantedAt;

  /// Consent schema version for future migrations
  final int version;

  /// Check if consent is valid (has required fields)
  bool get isValid => true;

  /// Check if edge processing was chosen
  bool get isEdgeProcessing => preference == ProcessingPreference.edge;

  /// Check if cloud processing was chosen
  bool get isCloudProcessing => preference == ProcessingPreference.cloud;

  /// Format grantedAt for display
  /// Per Dev Notes: Human-readable format (e.g., "February 3, 2026 at 10:15 AM")
  String get formattedGrantedAt {
    final localTime = grantedAt.toLocal();
    final dateFormat = DateFormat('MMMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    return '${dateFormat.format(localTime)} at ${timeFormat.format(localTime)}';
  }

  /// Create a copy with modified fields
  ConsentRecord copyWith({
    ProcessingPreference? preference,
    DateTime? grantedAt,
    int? version,
  }) {
    return ConsentRecord(
      preference: preference ?? this.preference,
      grantedAt: grantedAt ?? this.grantedAt,
      version: version ?? this.version,
    );
  }

  /// Serialize to JSON map
  Map<String, dynamic> toJson() {
    return {
      'preference': preference.toJson(),
      'grantedAt': grantedAt.toIso8601String(),
      'version': version,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ConsentRecord) return false;
    return preference == other.preference &&
        grantedAt == other.grantedAt &&
        version == other.version;
  }

  @override
  int get hashCode => Object.hash(preference, grantedAt, version);

  @override
  String toString() => 'ConsentRecord('
      'preference: ${preference.name}, '
      'grantedAt: $grantedAt, '
      'version: $version)';
}
