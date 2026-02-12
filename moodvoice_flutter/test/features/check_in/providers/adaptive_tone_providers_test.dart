import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/check_in/providers/adaptive_tone_providers.dart';

void main() {
  group('toneThemeProvider (Story 2.7, Task 2)', () {
    late ProviderContainer container;

    setUp(() {
      container = ProviderContainer();
    });

    tearDown(() {
      container.dispose();
    });

    test('returns standard theme for "standard"', () {
      final theme = container.read(toneThemeProvider('standard'));
      expect(theme.toneLevel, equals('standard'));
      expect(theme.visualIntensity, equals(1.0));
      expect(theme.primaryColor, equals(AppColors.toneStandardPrimary));
    });

    test('returns neutral theme for "neutral"', () {
      final theme = container.read(toneThemeProvider('neutral'));
      expect(theme.toneLevel, equals('neutral'));
      expect(theme.visualIntensity, equals(0.75));
      expect(theme.primaryColor, equals(AppColors.toneNeutralPrimary));
    });

    test('returns clinical theme for "clinical"', () {
      final theme = container.read(toneThemeProvider('clinical'));
      expect(theme.toneLevel, equals('clinical'));
      expect(theme.visualIntensity, equals(0.6));
      expect(theme.primaryColor, equals(AppColors.toneClinicalPrimary));
    });

    test('returns standard theme for unknown tone level', () {
      final theme = container.read(toneThemeProvider('unknown'));
      expect(theme.toneLevel, equals('standard'));
      expect(theme.visualIntensity, equals(1.0));
    });

    test('different tone levels return different themes', () {
      final standard = container.read(toneThemeProvider('standard'));
      final neutral = container.read(toneThemeProvider('neutral'));
      final clinical = container.read(toneThemeProvider('clinical'));

      expect(standard.primaryColor, isNot(equals(neutral.primaryColor)));
      expect(neutral.primaryColor, isNot(equals(clinical.primaryColor)));
    });
  });
}
