/// Processing preference for voice analysis (Story 1.4)
/// Per FR33, FR34: Users choose between edge and cloud processing
/// Per NFR9: Edge processing - voice never leaves device
/// Per NFR10: Cloud processing - deleted within 60 seconds
enum ProcessingPreference {
  /// On-device processing - voice never leaves the phone
  /// Maximum privacy, works offline, slightly less accurate
  edge,

  /// Cloud processing - more accurate emotion detection
  /// Encrypted, processed securely, deleted within 60 seconds
  cloud,
}

/// Extension methods for ProcessingPreference
extension ProcessingPreferenceExtension on ProcessingPreference {
  /// Human-readable display name
  String get displayName {
    return switch (this) {
      ProcessingPreference.edge => 'On-Device Processing',
      ProcessingPreference.cloud => 'Cloud Processing',
    };
  }

  /// Brief description of the processing choice
  String get description {
    return switch (this) {
      ProcessingPreference.edge =>
        'Your voice never leaves your device. Analysis happens locally for maximum privacy.',
      ProcessingPreference.cloud =>
        'More accurate emotion detection. Your voice is encrypted, processed securely, and deleted within 60 seconds.',
    };
  }

  /// Trust signal displayed on the card
  String get trustSignal {
    return switch (this) {
      ProcessingPreference.edge => 'Zero data transmission',
      ProcessingPreference.cloud => 'Encrypted + auto-deleted',
    };
  }

  /// List of benefits for display on consent cards
  List<String> get benefits {
    return switch (this) {
      ProcessingPreference.edge => [
          'Voice stays on your phone',
          'Maximum privacy',
          'Works offline',
        ],
      ProcessingPreference.cloud => [
          'More accurate emotion detection',
          'Encrypted & secure',
          'Deleted in 60 seconds',
        ],
    };
  }

  /// Serialize to JSON string
  String toJson() => name;

  /// Deserialize from JSON string
  static ProcessingPreference fromJson(String json) {
    return switch (json) {
      'edge' => ProcessingPreference.edge,
      'cloud' => ProcessingPreference.cloud,
      _ => throw ArgumentError('Invalid ProcessingPreference: $json'),
    };
  }
}
