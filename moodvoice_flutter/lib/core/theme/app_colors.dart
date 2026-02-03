import 'package:flutter/material.dart';

/// MoodVoice color palette - dark-first neuromorphic design
/// Per UX design specification: Custom design system with adaptive intensity
/// matching the tone system (Standard, Neutral, Clinical)
abstract final class AppColors {
  // Primary brand colors (dark-first palette)
  static const Color primary = Color(0xFF6C63FF);
  static const Color primaryLight = Color(0xFF9D97FF);
  static const Color primaryDark = Color(0xFF4A42CC);

  // Background colors (dark theme as default)
  static const Color background = Color(0xFF121212);
  static const Color backgroundElevated = Color(0xFF1E1E1E);
  static const Color backgroundCard = Color(0xFF252525);
  static const Color surface = Color(0xFF2C2C2C);
  static const Color surfaceElevated = Color(0xFF383838);

  // Neuromorphic shadow/highlight colors for depth
  static const Color shadowDark = Color(0xFF0A0A0A);
  static const Color shadowLight = Color(0xFF2A2A2A);
  static const Color highlightSubtle = Color(0xFF3D3D3D);

  // Text colors (WCAG 2.1 AA compliant - 4.5:1 contrast ratio)
  static const Color textPrimary = Color(0xFFF5F5F5);
  static const Color textSecondary = Color(0xFFB0B0B0);
  static const Color textTertiary = Color(0xFF808080);
  static const Color textDisabled = Color(0xFF5C5C5C);

  // Semantic colors
  static const Color success = Color(0xFF4CAF50);
  static const Color warning = Color(0xFFFFC107);
  static const Color error = Color(0xFFEF5350);
  static const Color info = Color(0xFF2196F3);

  // Readiness score gradient colors
  static const Color readinessLow = Color(0xFFEF5350); // 1-3
  static const Color readinessMedium = Color(0xFFFFC107); // 4-6
  static const Color readinessHigh = Color(0xFF4CAF50); // 7-10

  // Adaptive tone intensity colors
  // Standard tone (warm, supportive) - Readiness 6-10
  static const Color toneStandardPrimary = Color(0xFF6C63FF);
  static const Color toneStandardAccent = Color(0xFF9D97FF);
  static const Color toneStandardBackground = Color(0xFF121212);

  // Neutral tone (measured, direct) - Readiness 3-5
  static const Color toneNeutralPrimary = Color(0xFF78909C);
  static const Color toneNeutralAccent = Color(0xFF90A4AE);
  static const Color toneNeutralBackground = Color(0xFF101010);

  // Clinical tone (gentle but serious, safety-focused) - Readiness 1-2 or crisis
  static const Color toneClinicalPrimary = Color(0xFF5C6BC0);
  static const Color toneClinicalAccent = Color(0xFF7986CB);
  static const Color toneClinicalBackground = Color(0xFF0E0E0E);
  static const Color toneClinicalCrisis = Color(0xFFE57373); // Subtle red accent

  // Crisis mode specific colors
  static const Color crisisBanner = Color(0xFF4A0000);
  static const Color crisisText = Color(0xFFFFCDD2);
  static const Color crisisButton = Color(0xFFE53935);

  // Dividers and borders
  static const Color divider = Color(0xFF3D3D3D);
  static const Color border = Color(0xFF4A4A4A);
  static const Color borderFocused = Color(0xFF6C63FF);

  // Interactive states
  static const Color ripple = Color(0x1FFFFFFF);
  static const Color splash = Color(0x2F6C63FF);
  static const Color hover = Color(0x0FFFFFFF);
  static const Color pressed = Color(0x1F000000);
  static const Color disabled = Color(0xFF3D3D3D);

  // Gradient helpers
  static const LinearGradient primaryGradient = LinearGradient(
    colors: [primaryLight, primary, primaryDark],
    begin: Alignment.topLeft,
    end: Alignment.bottomRight,
  );

  static const LinearGradient readinessGradient = LinearGradient(
    colors: [readinessLow, readinessMedium, readinessHigh],
    begin: Alignment.centerLeft,
    end: Alignment.centerRight,
  );

  /// Get readiness color based on score (1-10)
  static Color getReadinessColor(int score) {
    if (score <= 3) return readinessLow;
    if (score <= 6) return readinessMedium;
    return readinessHigh;
  }

  /// Get tone colors based on current tone level
  static ({Color primary, Color accent, Color background}) getToneColors(
    ToneLevel tone,
  ) {
    return switch (tone) {
      ToneLevel.standard => (
          primary: toneStandardPrimary,
          accent: toneStandardAccent,
          background: toneStandardBackground,
        ),
      ToneLevel.neutral => (
          primary: toneNeutralPrimary,
          accent: toneNeutralAccent,
          background: toneNeutralBackground,
        ),
      ToneLevel.clinical => (
          primary: toneClinicalPrimary,
          accent: toneClinicalAccent,
          background: toneClinicalBackground,
        ),
    };
  }
}

/// Tone levels for adaptive response system
/// Per FR15, FR16: System adjusts tone intensity based on emotional state
enum ToneLevel {
  /// Warm, supportive, encouraging (score 6-10)
  standard,

  /// Measured, direct, less cheerful (score 3-5)
  neutral,

  /// Gentle but serious, safety-focused (score 1-2 or crisis)
  clinical,
}
