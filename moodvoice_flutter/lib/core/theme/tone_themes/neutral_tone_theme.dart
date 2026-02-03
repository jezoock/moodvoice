import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';

/// Neutral tone theme - measured, direct, less cheerful
/// Used when Readiness Score is 3-5
/// Per FR15, FR16: Adaptive tone intensity based on emotional state
class NeutralToneTheme {
  const NeutralToneTheme._();

  /// Primary color for neutral tone
  static const Color primary = AppColors.toneNeutralPrimary;

  /// Accent color for neutral tone
  static const Color accent = AppColors.toneNeutralAccent;

  /// Background color for neutral tone
  static const Color background = AppColors.toneNeutralBackground;

  /// Get ThemeData modifications for neutral tone
  static ThemeData applyToTheme(ThemeData baseTheme) {
    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: primary,
        secondary: accent,
      ),
      scaffoldBackgroundColor: background,
    );
  }

  /// Neutral tone visual intensity - slightly muted
  static const double visualIntensity = 0.75;

  /// Animation curve for neutral tone - more measured
  static const Curve animationCurve = Curves.easeOut;

  /// Animation duration for neutral tone - slightly slower
  static const Duration animationDuration = AppTheme.animationSlow;

  /// Message tone descriptors
  static const String toneDescription = 'measured, direct, grounded';
  static const String greetingPrefix = 'Hello';
  static const String encouragementPhrase = "It's okay to feel this way";
}
