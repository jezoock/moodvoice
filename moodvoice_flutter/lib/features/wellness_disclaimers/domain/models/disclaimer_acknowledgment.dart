import 'package:intl/intl.dart';

/// Record of user's acknowledgment of wellness disclaimers (Story 1.7)
/// Per FR38: Required disclaimers indicating MoodVoice is not a medical device
/// Per AC #3: Timestamp persisted locally and synced to server
class DisclaimerAcknowledgment {
  const DisclaimerAcknowledgment({
    required this.acknowledgedAt,
    this.version = currentVersion,
  });

  /// Create a new acknowledgment record with current UTC time
  factory DisclaimerAcknowledgment.now() {
    return DisclaimerAcknowledgment(
      acknowledgedAt: DateTime.now().toUtc(),
      version: currentVersion,
    );
  }

  /// Deserialize from JSON map
  factory DisclaimerAcknowledgment.fromJson(Map<String, dynamic> json) {
    return DisclaimerAcknowledgment(
      acknowledgedAt: DateTime.parse(json['acknowledgedAt'] as String),
      version: json['version'] as String,
    );
  }

  /// Current disclaimer version for re-acknowledgment if disclaimers change
  static const String currentVersion = '1.0';

  /// UTC timestamp when disclaimers were acknowledged
  /// Per architecture: Store timestamps in UTC, convert to local in presentation
  final DateTime acknowledgedAt;

  /// Disclaimer version that was acknowledged
  /// Allows re-prompting if disclaimers change significantly
  final String version;

  /// Check if this acknowledgment is for the current disclaimer version
  bool get isCurrentVersion => version == currentVersion;

  /// Format acknowledgedAt for display
  /// Per Dev Notes: Human-readable format (e.g., "February 5, 2026 at 3:30 PM")
  String get formattedAcknowledgedAt {
    final localTime = acknowledgedAt.toLocal();
    final dateFormat = DateFormat('MMMM d, yyyy');
    final timeFormat = DateFormat('h:mm a');
    return '${dateFormat.format(localTime)} at ${timeFormat.format(localTime)}';
  }

  /// Create a copy with modified fields
  DisclaimerAcknowledgment copyWith({
    DateTime? acknowledgedAt,
    String? version,
  }) {
    return DisclaimerAcknowledgment(
      acknowledgedAt: acknowledgedAt ?? this.acknowledgedAt,
      version: version ?? this.version,
    );
  }

  /// Serialize to JSON map
  Map<String, dynamic> toJson() {
    return {
      'acknowledgedAt': acknowledgedAt.toIso8601String(),
      'version': version,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! DisclaimerAcknowledgment) return false;
    return acknowledgedAt == other.acknowledgedAt && version == other.version;
  }

  @override
  int get hashCode => Object.hash(acknowledgedAt, version);

  @override
  String toString() => 'DisclaimerAcknowledgment('
      'acknowledgedAt: $acknowledgedAt, '
      'version: $version)';
}
