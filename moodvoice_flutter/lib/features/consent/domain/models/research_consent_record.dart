import 'package:flutter/foundation.dart';
import 'package:intl/intl.dart';

/// Record of user's research contribution consent (Story 1.5)
/// Per FR35: Optional anonymized data contribution
/// Per NFR15: No PII in research data
@immutable
class ResearchConsentRecord {
  const ResearchConsentRecord({
    required this.isOptedIn,
    required this.grantedAt,
    this.version = currentVersion,
  });

  /// Create a new consent record with current UTC time for opt-in
  factory ResearchConsentRecord.optIn() {
    return ResearchConsentRecord(
      isOptedIn: true,
      grantedAt: DateTime.now().toUtc(),
    );
  }

  /// Create a new consent record with current UTC time for opt-out
  factory ResearchConsentRecord.optOut() {
    return ResearchConsentRecord(
      isOptedIn: false,
      grantedAt: DateTime.now().toUtc(),
    );
  }

  /// Deserialize from JSON map
  factory ResearchConsentRecord.fromJson(Map<String, dynamic> json) {
    return ResearchConsentRecord(
      isOptedIn: json['isOptedIn'] as bool,
      grantedAt: DateTime.parse(json['grantedAt'] as String),
      version: json['version'] as int,
    );
  }

  /// Current consent version for schema migrations
  static const int currentVersion = 1;

  /// Whether user opted in to research contribution
  final bool isOptedIn;

  /// UTC timestamp when consent choice was made
  /// Per architecture: Store timestamps in UTC, convert to local in presentation
  final DateTime grantedAt;

  /// Consent schema version for future migrations
  final int version;

  /// Check if consent is valid (has required fields)
  bool get isValid => true;

  /// Format grantedAt for display
  /// Per Dev Notes: Human-readable format (e.g., "February 3, 2026 at 10:15 AM")
  String get formattedGrantedAt {
    final localTime = grantedAt.toLocal();
    final dateFormat = DateFormat('MMMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    return '${dateFormat.format(localTime)} at ${timeFormat.format(localTime)}';
  }

  /// Create a copy with modified fields
  ResearchConsentRecord copyWith({
    bool? isOptedIn,
    DateTime? grantedAt,
    int? version,
  }) {
    return ResearchConsentRecord(
      isOptedIn: isOptedIn ?? this.isOptedIn,
      grantedAt: grantedAt ?? this.grantedAt,
      version: version ?? this.version,
    );
  }

  /// Serialize to JSON map
  Map<String, dynamic> toJson() {
    return {
      'isOptedIn': isOptedIn,
      'grantedAt': grantedAt.toIso8601String(),
      'version': version,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ResearchConsentRecord) return false;
    return isOptedIn == other.isOptedIn &&
        grantedAt == other.grantedAt &&
        version == other.version;
  }

  @override
  int get hashCode => Object.hash(isOptedIn, grantedAt, version);

  @override
  String toString() => 'ResearchConsentRecord('
      'isOptedIn: $isOptedIn, '
      'grantedAt: $grantedAt, '
      'version: $version)';
}
