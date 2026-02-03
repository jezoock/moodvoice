import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';

/// Clinical tone theme - gentle but serious, safety-focused
/// Used when Readiness Score is 1-2 or crisis indicators detected
/// Per FR15, FR16: Adaptive tone intensity based on emotional state
class ClinicalToneTheme {
  const ClinicalToneTheme._();

  /// Primary color for clinical tone
  static const Color primary = AppColors.toneClinicalPrimary;

  /// Accent color for clinical tone
  static const Color accent = AppColors.toneClinicalAccent;

  /// Background color for clinical tone
  static const Color background = AppColors.toneClinicalBackground;

  /// Crisis accent color for urgent elements
  static const Color crisisAccent = AppColors.toneClinicalCrisis;

  /// Get ThemeData modifications for clinical tone
  static ThemeData applyToTheme(ThemeData baseTheme) {
    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: primary,
        secondary: accent,
        error: crisisAccent,
      ),
      scaffoldBackgroundColor: background,
    );
  }

  /// Clinical tone visual intensity - calm and focused
  static const double visualIntensity = 0.6;

  /// Animation curve for clinical tone - very gentle
  static const Curve animationCurve = Curves.easeOutCubic;

  /// Animation duration for clinical tone - slow and calming
  static const Duration animationDuration = Duration(milliseconds: 500);

  /// Message tone descriptors
  static const String toneDescription = 'gentle, serious, supportive';
  static const String greetingPrefix = "I'm here for you";
  static const String encouragementPhrase = "You don't have to face this alone";

  /// Crisis-specific messaging
  static const String crisisResourcePrompt = 'Help is available right now';
  static const String crisisHotlineLabel = 'Crisis Hotline';

  /// Visual modifications for crisis mode
  static BoxDecoration get crisisBannerDecoration => BoxDecoration(
        color: AppColors.crisisBanner,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        border: Border.all(
          color: crisisAccent.withOpacity(0.5),
        ),
      );
}
