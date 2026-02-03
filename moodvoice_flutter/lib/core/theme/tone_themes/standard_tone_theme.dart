import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';

/// Standard tone theme - warm, supportive, encouraging
/// Used when Readiness Score is 6-10
/// Per FR15, FR16: Adaptive tone intensity based on emotional state
class StandardToneTheme {
  const StandardToneTheme._();

  /// Primary color for standard tone
  static const Color primary = AppColors.toneStandardPrimary;

  /// Accent color for standard tone
  static const Color accent = AppColors.toneStandardAccent;

  /// Background color for standard tone
  static const Color background = AppColors.toneStandardBackground;

  /// Get ThemeData modifications for standard tone
  static ThemeData applyToTheme(ThemeData baseTheme) {
    return baseTheme.copyWith(
      colorScheme: baseTheme.colorScheme.copyWith(
        primary: primary,
        secondary: accent,
      ),
      scaffoldBackgroundColor: background,
    );
  }

  /// Standard tone visual intensity - full vibrancy
  static const double visualIntensity = 1.0;

  /// Animation curve for standard tone - smooth and natural
  static const Curve animationCurve = Curves.easeInOut;

  /// Animation duration for standard tone
  static const Duration animationDuration = AppTheme.animationNormal;

  /// Message tone descriptors
  static const String toneDescription = 'warm, supportive, encouraging';
  static const String greetingPrefix = 'Great to see you';
  static const String encouragementPhrase = "You're doing well";
}
