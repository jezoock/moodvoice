import 'package:flutter/foundation.dart';
import 'package:moodvoice_flutter/features/trusted_circle/domain/models/notification_tier.dart';

/// A trusted emergency contact for the Trusted Circle feature (Story 1.6)
/// Per FR36: Users can set up emergency contacts during onboarding
/// Per NFR13: Contact data encrypted with separate key
@immutable
class TrustedContact {
  const TrustedContact({
    required this.id,
    required this.name,
    required this.phoneNumber,
    required this.relationship,
    required this.notificationTier,
    required this.createdAt,
  });

  /// Create a new contact with generated ID and current timestamp
  factory TrustedContact.create({
    required String name,
    required String phoneNumber,
    required String relationship,
    NotificationTier notificationTier = NotificationTier.tier2ImOkayFirst,
  }) {
    return TrustedContact(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      name: name,
      phoneNumber: phoneNumber,
      relationship: relationship,
      notificationTier: notificationTier,
      createdAt: DateTime.now().toUtc(),
    );
  }

  /// Deserialize from JSON map
  factory TrustedContact.fromJson(Map<String, dynamic> json) {
    return TrustedContact(
      id: json['id'] as String,
      name: json['name'] as String,
      phoneNumber: json['phoneNumber'] as String,
      relationship: json['relationship'] as String,
      notificationTier: NotificationTierExtension.fromJson(
        json['notificationTier'] as String,
      ),
      createdAt: DateTime.parse(json['createdAt'] as String),
    );
  }

  /// Unique identifier for this contact
  final String id;

  /// Contact's name (2-50 characters)
  final String name;

  /// Contact's phone number (E.164 or local format)
  final String phoneNumber;

  /// Relationship to user (Family, Friend, Partner, Other)
  final String relationship;

  /// Notification tier controlling when/how contact is notified
  final NotificationTier notificationTier;

  /// UTC timestamp when contact was added
  final DateTime createdAt;

  /// Create a copy with modified fields
  TrustedContact copyWith({
    String? id,
    String? name,
    String? phoneNumber,
    String? relationship,
    NotificationTier? notificationTier,
    DateTime? createdAt,
  }) {
    return TrustedContact(
      id: id ?? this.id,
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      relationship: relationship ?? this.relationship,
      notificationTier: notificationTier ?? this.notificationTier,
      createdAt: createdAt ?? this.createdAt,
    );
  }

  /// Serialize to JSON map
  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'phoneNumber': phoneNumber,
      'relationship': relationship,
      'notificationTier': notificationTier.toJson(),
      'createdAt': createdAt.toIso8601String(),
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! TrustedContact) return false;
    return id == other.id &&
        name == other.name &&
        phoneNumber == other.phoneNumber &&
        relationship == other.relationship &&
        notificationTier == other.notificationTier &&
        createdAt == other.createdAt;
  }

  @override
  int get hashCode => Object.hash(
        id,
        name,
        phoneNumber,
        relationship,
        notificationTier,
        createdAt,
      );

  @override
  String toString() => 'TrustedContact('
      'id: $id, '
      'name: $name, '
      'phoneNumber: $phoneNumber, '
      'relationship: $relationship, '
      'notificationTier: ${notificationTier.name}, '
      'createdAt: $createdAt)';
}

/// Common relationship options
abstract final class ContactRelationship {
  static const String family = 'Family';
  static const String friend = 'Friend';
  static const String partner = 'Partner';
  static const String other = 'Other';

  static const List<String> all = [family, friend, partner, other];
}

/// Validation helpers for TrustedContact fields
abstract final class TrustedContactValidation {
  /// Maximum number of trusted contacts allowed
  static const int maxContacts = 3;

  /// Minimum name length
  static const int minNameLength = 2;

  /// Maximum name length
  static const int maxNameLength = 50;

  /// Validate name field
  static String? validateName(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Name is required';
    }
    if (value.trim().length < minNameLength) {
      return 'Name must be at least $minNameLength characters';
    }
    if (value.trim().length > maxNameLength) {
      return 'Name must be less than $maxNameLength characters';
    }
    return null;
  }

  /// Validate phone number field (basic validation)
  static String? validatePhoneNumber(String? value) {
    if (value == null || value.trim().isEmpty) {
      return 'Phone number is required';
    }
    // Remove common formatting characters
    final cleaned = value.replaceAll(RegExp(r'[\s\-\(\)\.]'), '');
    // Check for reasonable phone number pattern
    if (!RegExp(r'^\+?[0-9]{7,15}$').hasMatch(cleaned)) {
      return 'Please enter a valid phone number';
    }
    return null;
  }

  /// Validate relationship field
  static String? validateRelationship(String? value) {
    if (value == null || value.isEmpty) {
      return 'Please select a relationship';
    }
    return null;
  }

  /// Check if a phone number already exists in the contacts list
  static bool isDuplicatePhoneNumber(
    String phoneNumber,
    List<TrustedContact> contacts, {
    String? excludeId,
  }) {
    final normalizedNew = _normalizePhoneNumber(phoneNumber);
    return contacts.any((contact) {
      if (excludeId != null && contact.id == excludeId) return false;
      return _normalizePhoneNumber(contact.phoneNumber) == normalizedNew;
    });
  }

  /// Normalize phone number for comparison
  static String _normalizePhoneNumber(String phone) {
    return phone.replaceAll(RegExp(r'[\s\-\(\)\.\+]'), '');
  }
}
