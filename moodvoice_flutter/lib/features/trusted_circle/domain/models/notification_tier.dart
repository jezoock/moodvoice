/// Notification tier levels for Trusted Circle contacts (Story 1.6)
/// Per FR37: Tiered crisis consent - user controls how contacts are notified
enum NotificationTier {
  /// Tier 1: App checks in more frequently on difficult days
  /// User gets extra prompts but no external contact
  tier1FrequentCheckIn,

  /// Tier 2: App sends "I'm Okay?" prompt before contacting anyone (DEFAULT)
  /// User always has chance to respond before notification is sent
  tier2ImOkayFirst,

  /// Tier 3: App can notify contact if user doesn't respond within timeout
  /// Maximum protection - contact may be notified automatically
  tier3AutoNotify,
}

/// Extension methods for NotificationTier
extension NotificationTierExtension on NotificationTier {
  /// Get user-friendly display label
  String get label {
    return switch (this) {
      NotificationTier.tier1FrequentCheckIn => 'Check In More Often',
      NotificationTier.tier2ImOkayFirst => 'Ask Me First',
      NotificationTier.tier3AutoNotify => 'Auto-Notify',
    };
  }

  /// Get description explaining the tier behavior
  String get description {
    return switch (this) {
      NotificationTier.tier1FrequentCheckIn =>
        'App will prompt you more often on difficult days. Your contact is never notified.',
      NotificationTier.tier2ImOkayFirst =>
        "App will always ask if you're okay before contacting anyone. Recommended.",
      NotificationTier.tier3AutoNotify =>
        "If you don't respond to a check-in within 30 minutes, your contact may be notified.",
    };
  }

  /// Get short description for card display
  String get shortDescription {
    return switch (this) {
      NotificationTier.tier1FrequentCheckIn => 'Extra check-ins only',
      NotificationTier.tier2ImOkayFirst => 'Always asks you first',
      NotificationTier.tier3AutoNotify => 'May notify if no response',
    };
  }

  /// Serialize to string for storage
  String toJson() => name;

  /// Deserialize from string
  static NotificationTier fromJson(String json) {
    return NotificationTier.values.firstWhere(
      (tier) => tier.name == json,
      orElse: () => NotificationTier.tier2ImOkayFirst, // Safe default
    );
  }
}
