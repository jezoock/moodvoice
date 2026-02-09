import 'package:moodvoice_flutter/features/wellness_disclaimers/domain/models/crisis_hotline.dart';

/// Service providing crisis hotline information (Story 1.7)
/// Per AC #4: Crisis hotline numbers visible (1 tap away)
/// Per Task 2.1: National hotlines with future localization support
class CrisisHotlinesService {
  /// US-based crisis hotlines
  /// Per Task 2.1 requirements
  static const List<CrisisHotline> _usHotlines = [
    CrisisHotline(
      name: 'National Suicide Prevention Lifeline',
      phoneNumber: '988',
      description: '24/7 free, confidential support for people in distress',
    ),
    CrisisHotline(
      name: 'Crisis Text Line',
      phoneNumber: '741741',
      description: 'Text HOME to connect with a trained crisis counselor',
      isTextLine: true,
    ),
    CrisisHotline(
      name: 'SAMHSA National Helpline',
      phoneNumber: '1-800-662-4357',
      description: 'Treatment referral and information service, 24/7',
    ),
  ];

  /// Get all crisis hotlines (defaults to US)
  /// Per AC #4: Always accessible, never hidden behind multiple taps
  List<CrisisHotline> getCrisisHotlines() {
    return _usHotlines;
  }

  /// Get crisis hotlines for a specific country
  /// Per Task 2.1: Support future localization (country-based)
  List<CrisisHotline> getCrisisHotlinesForCountry(String countryCode) {
    // Currently only supports US
    // Future: Add international hotlines
    if (countryCode.toUpperCase() == 'US') {
      return _usHotlines;
    }
    return [];
  }
}
