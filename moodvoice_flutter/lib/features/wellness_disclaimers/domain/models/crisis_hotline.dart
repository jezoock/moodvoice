/// Crisis hotline information for immediate help (Story 1.7)
/// Per AC #4: Crisis hotline numbers visible (1 tap away)
/// Per Crisis Resources Design: Always accessible, tappable for immediate action
class CrisisHotline {
  const CrisisHotline({
    required this.name,
    required this.phoneNumber,
    required this.description,
    this.country = 'US',
    this.isTextLine = false,
  });

  /// Display name of the hotline
  final String name;

  /// Phone number or short code (e.g., "988", "741741")
  final String phoneNumber;

  /// Brief description of the service
  final String description;

  /// Country code (ISO 3166-1 alpha-2), defaults to "US"
  final String country;

  /// Whether this is a text-based service (SMS vs phone call)
  final bool isTextLine;

  /// Get the URI for launching phone/SMS
  /// Per Task 4.3: tel: for calls, sms: for text lines
  Uri get phoneUri {
    if (isTextLine) {
      return Uri.parse('sms:$phoneNumber');
    }
    return Uri.parse('tel:$phoneNumber');
  }

  /// Create a copy with modified fields
  CrisisHotline copyWith({
    String? name,
    String? phoneNumber,
    String? description,
    String? country,
    bool? isTextLine,
  }) {
    return CrisisHotline(
      name: name ?? this.name,
      phoneNumber: phoneNumber ?? this.phoneNumber,
      description: description ?? this.description,
      country: country ?? this.country,
      isTextLine: isTextLine ?? this.isTextLine,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CrisisHotline) return false;
    return name == other.name &&
        phoneNumber == other.phoneNumber &&
        description == other.description &&
        country == other.country &&
        isTextLine == other.isTextLine;
  }

  @override
  int get hashCode =>
      Object.hash(name, phoneNumber, description, country, isTextLine);

  @override
  String toString() => 'CrisisHotline('
      'name: $name, '
      'phoneNumber: $phoneNumber, '
      'description: $description, '
      'country: $country, '
      'isTextLine: $isTextLine)';
}
