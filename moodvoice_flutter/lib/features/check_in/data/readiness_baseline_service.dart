import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';

/// Service for calculating personal readiness baseline (Story 2.6, Task 1)
/// Per FR9: Compares current score to personal baseline (rolling average of last 7 check-ins)
class ReadinessBaselineService {
  ReadinessBaselineService({required CheckInRepository repository})
      : _repository = repository;

  final CheckInRepository _repository;

  /// Calculate baseline as average of last 7 check-in readiness scores.
  /// Returns null if fewer than 2 check-ins exist (need history for meaningful comparison).
  Future<double?> calculateBaseline() async {
    final results = await _repository.getRecentResults();
    if (results.length < 2) return null;

    final sum =
        results.fold<int>(0, (sum, r) => sum + r.readinessScore);
    return sum / results.length;
  }

  /// Compare a current score to the user's personal baseline.
  Future<BaselineComparison> compareToBaseline(int currentScore) async {
    final baseline = await calculateBaseline();
    return BaselineComparison.fromScore(currentScore, baseline);
  }
}
