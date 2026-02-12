import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/tone_themes/clinical_tone_theme.dart';
import 'package:moodvoice_flutter/core/theme/tone_themes/neutral_tone_theme.dart';
import 'package:moodvoice_flutter/core/theme/tone_themes/standard_tone_theme.dart';

/// Bundles tone theme visual properties into a single value object (Story 2.7, Task 2).
/// Maps from existing ToneTheme class constants.
class ToneThemeData {
  const ToneThemeData({
    required this.toneLevel,
    required this.visualIntensity,
    required this.primaryColor,
    required this.accentColor,
    required this.backgroundColor,
    required this.animationCurve,
    required this.animationDuration,
    required this.greetingPrefix,
    required this.encouragementPhrase,
  });

  /// Standard tone: warm, supportive, encouraging (score 6-10)
  factory ToneThemeData.standard() => const ToneThemeData(
        toneLevel: 'standard',
        visualIntensity: StandardToneTheme.visualIntensity,
        primaryColor: StandardToneTheme.primary,
        accentColor: StandardToneTheme.accent,
        backgroundColor: StandardToneTheme.background,
        animationCurve: StandardToneTheme.animationCurve,
        animationDuration: AppTheme.animationNormal,
        greetingPrefix: StandardToneTheme.greetingPrefix,
        encouragementPhrase: StandardToneTheme.encouragementPhrase,
      );

  /// Neutral tone: measured, direct, grounded (score 3-5)
  factory ToneThemeData.neutral() => const ToneThemeData(
        toneLevel: 'neutral',
        visualIntensity: NeutralToneTheme.visualIntensity,
        primaryColor: NeutralToneTheme.primary,
        accentColor: NeutralToneTheme.accent,
        backgroundColor: NeutralToneTheme.background,
        animationCurve: NeutralToneTheme.animationCurve,
        animationDuration: AppTheme.animationSlow,
        greetingPrefix: NeutralToneTheme.greetingPrefix,
        encouragementPhrase: NeutralToneTheme.encouragementPhrase,
      );

  /// Clinical tone: gentle, serious, safety-focused (score 1-2)
  factory ToneThemeData.clinical() => const ToneThemeData(
        toneLevel: 'clinical',
        visualIntensity: ClinicalToneTheme.visualIntensity,
        primaryColor: ClinicalToneTheme.primary,
        accentColor: ClinicalToneTheme.accent,
        backgroundColor: ClinicalToneTheme.background,
        animationCurve: ClinicalToneTheme.animationCurve,
        animationDuration: ClinicalToneTheme.animationDuration,
        greetingPrefix: ClinicalToneTheme.greetingPrefix,
        encouragementPhrase: ClinicalToneTheme.encouragementPhrase,
      );

  /// Create from tone level string
  factory ToneThemeData.fromToneLevel(String toneLevel) {
    return switch (toneLevel) {
      'neutral' => ToneThemeData.neutral(),
      'clinical' => ToneThemeData.clinical(),
      _ => ToneThemeData.standard(),
    };
  }

  final String toneLevel;
  final double visualIntensity;
  final Color primaryColor;
  final Color accentColor;
  final Color backgroundColor;
  final Curve animationCurve;
  final Duration animationDuration;
  final String greetingPrefix;
  final String encouragementPhrase;
}
