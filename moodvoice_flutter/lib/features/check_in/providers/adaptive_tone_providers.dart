import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';

/// Provider that returns ToneThemeData for a given tone level string (Story 2.7, Task 2).
/// Usage: `ref.watch(toneThemeProvider('standard'))`
final toneThemeProvider = Provider.family<ToneThemeData, String>(
  (ref, toneLevel) => ToneThemeData.fromToneLevel(toneLevel),
);
