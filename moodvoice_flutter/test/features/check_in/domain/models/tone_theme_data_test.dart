import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';

void main() {
  group('ToneThemeData (Story 2.7, Task 2)', () {
    group('factory constructors', () {
      test('standard() produces correct visual intensity', () {
        final theme = ToneThemeData.standard();
        expect(theme.visualIntensity, equals(1.0));
      });

      test('standard() uses correct colors', () {
        final theme = ToneThemeData.standard();
        expect(theme.primaryColor, equals(AppColors.toneStandardPrimary));
        expect(theme.accentColor, equals(AppColors.toneStandardAccent));
        expect(
          theme.backgroundColor,
          equals(AppColors.toneStandardBackground),
        );
      });

      test('standard() uses easeInOut animation', () {
        final theme = ToneThemeData.standard();
        expect(theme.animationCurve, equals(Curves.easeInOut));
        expect(
          theme.animationDuration,
          equals(const Duration(milliseconds: 250)),
        );
      });

      test('standard() has correct encouragement phrase', () {
        final theme = ToneThemeData.standard();
        expect(theme.encouragementPhrase, equals("You're doing well"));
        expect(theme.greetingPrefix, equals('Great to see you'));
      });

      test('neutral() produces correct visual intensity', () {
        final theme = ToneThemeData.neutral();
        expect(theme.visualIntensity, equals(0.75));
      });

      test('neutral() uses correct colors', () {
        final theme = ToneThemeData.neutral();
        expect(theme.primaryColor, equals(AppColors.toneNeutralPrimary));
        expect(theme.accentColor, equals(AppColors.toneNeutralAccent));
        expect(
          theme.backgroundColor,
          equals(AppColors.toneNeutralBackground),
        );
      });

      test('neutral() uses easeOut animation', () {
        final theme = ToneThemeData.neutral();
        expect(theme.animationCurve, equals(Curves.easeOut));
        expect(
          theme.animationDuration,
          equals(const Duration(milliseconds: 400)),
        );
      });

      test('neutral() has correct encouragement phrase', () {
        final theme = ToneThemeData.neutral();
        expect(
          theme.encouragementPhrase,
          equals("It's okay to feel this way"),
        );
        expect(theme.greetingPrefix, equals('Hello'));
      });

      test('clinical() produces correct visual intensity', () {
        final theme = ToneThemeData.clinical();
        expect(theme.visualIntensity, equals(0.6));
      });

      test('clinical() uses correct colors', () {
        final theme = ToneThemeData.clinical();
        expect(theme.primaryColor, equals(AppColors.toneClinicalPrimary));
        expect(theme.accentColor, equals(AppColors.toneClinicalAccent));
        expect(
          theme.backgroundColor,
          equals(AppColors.toneClinicalBackground),
        );
      });

      test('clinical() uses easeOutCubic animation', () {
        final theme = ToneThemeData.clinical();
        expect(theme.animationCurve, equals(Curves.easeOutCubic));
        expect(
          theme.animationDuration,
          equals(const Duration(milliseconds: 500)),
        );
      });

      test('clinical() has correct encouragement phrase', () {
        final theme = ToneThemeData.clinical();
        expect(
          theme.encouragementPhrase,
          equals("You don't have to face this alone"),
        );
        expect(theme.greetingPrefix, equals("I'm here for you"));
      });
    });

    group('fromToneLevel factory', () {
      test('standard string maps to standard theme', () {
        final theme = ToneThemeData.fromToneLevel('standard');
        expect(theme.visualIntensity, equals(1.0));
        expect(theme.primaryColor, equals(AppColors.toneStandardPrimary));
      });

      test('neutral string maps to neutral theme', () {
        final theme = ToneThemeData.fromToneLevel('neutral');
        expect(theme.visualIntensity, equals(0.75));
        expect(theme.primaryColor, equals(AppColors.toneNeutralPrimary));
      });

      test('clinical string maps to clinical theme', () {
        final theme = ToneThemeData.fromToneLevel('clinical');
        expect(theme.visualIntensity, equals(0.6));
        expect(theme.primaryColor, equals(AppColors.toneClinicalPrimary));
      });

      test('unknown string defaults to standard', () {
        final theme = ToneThemeData.fromToneLevel('unknown');
        expect(theme.visualIntensity, equals(1.0));
        expect(theme.primaryColor, equals(AppColors.toneStandardPrimary));
      });
    });

    group('distinct visual properties across tones', () {
      test('all 3 tones have distinct visual intensity', () {
        final standard = ToneThemeData.standard();
        final neutral = ToneThemeData.neutral();
        final clinical = ToneThemeData.clinical();

        expect(standard.visualIntensity, isNot(equals(neutral.visualIntensity)));
        expect(neutral.visualIntensity, isNot(equals(clinical.visualIntensity)));
        expect(
          standard.visualIntensity,
          isNot(equals(clinical.visualIntensity)),
        );
      });

      test('all 3 tones have distinct primary colors', () {
        final standard = ToneThemeData.standard();
        final neutral = ToneThemeData.neutral();
        final clinical = ToneThemeData.clinical();

        expect(standard.primaryColor, isNot(equals(neutral.primaryColor)));
        expect(neutral.primaryColor, isNot(equals(clinical.primaryColor)));
      });

      test('all 3 tones have distinct encouragement phrases', () {
        final standard = ToneThemeData.standard();
        final neutral = ToneThemeData.neutral();
        final clinical = ToneThemeData.clinical();

        expect(
          standard.encouragementPhrase,
          isNot(equals(neutral.encouragementPhrase)),
        );
        expect(
          neutral.encouragementPhrase,
          isNot(equals(clinical.encouragementPhrase)),
        );
      });
    });

    group('toneLevel property', () {
      test('standard theme returns standard', () {
        expect(ToneThemeData.standard().toneLevel, equals('standard'));
      });

      test('neutral theme returns neutral', () {
        expect(ToneThemeData.neutral().toneLevel, equals('neutral'));
      });

      test('clinical theme returns clinical', () {
        expect(ToneThemeData.clinical().toneLevel, equals('clinical'));
      });
    });
  });
}
