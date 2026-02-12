import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/check_in/data/readiness_baseline_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';

/// Provider for ReadinessBaselineService (Story 2.6, Task 2)
final readinessBaselineServiceProvider =
    Provider<ReadinessBaselineService>((ref) {
  final repository = ref.watch(checkInRepositoryProvider);
  return ReadinessBaselineService(repository: repository);
});

/// Provider for baseline comparison given a current readiness score (Story 2.6, Task 2)
/// Usage: ref.watch(baselineComparisonProvider(score))
final baselineComparisonProvider =
    FutureProvider.family<BaselineComparison, int>((ref, currentScore) async {
  final service = ref.watch(readinessBaselineServiceProvider);
  return service.compareToBaseline(currentScore);
});
