import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';

/// Provider for confirmation statistics (Story 2.5, Task 7)
/// Tracks correction rate for future ML improvement (AC #5).
/// Read-only analytics provider — actual ML retraining is out of scope.
final confirmationStatsProvider = FutureProvider<ConfirmationStats>((ref) async {
  final repository = ref.watch(checkInRepositoryProvider);
  final results = await repository.getAllResults();

  var confirmed = 0;
  var corrected = 0;
  var skipped = 0;

  for (final result in results) {
    if (result.isConfirmed) {
      if (result.wasCorrected) {
        corrected++;
      } else {
        confirmed++;
      }
    } else {
      skipped++;
    }
  }

  final total = results.length;
  return ConfirmationStats(
    totalCheckIns: total,
    confirmed: confirmed,
    corrected: corrected,
    skipped: skipped,
  );
});

/// Statistics about emotion confirmations and corrections
class ConfirmationStats {
  const ConfirmationStats({
    required this.totalCheckIns,
    required this.confirmed,
    required this.corrected,
    required this.skipped,
  });

  final int totalCheckIns;
  final int confirmed;
  final int corrected;
  final int skipped;

  /// Percentage of check-ins where user corrected the detected emotion
  double get correctionRate {
    final interacted = confirmed + corrected;
    if (interacted == 0) return 0;
    return corrected / interacted;
  }

  /// Percentage of check-ins where user confirmed the detection
  double get confirmationRate {
    final interacted = confirmed + corrected;
    if (interacted == 0) return 0;
    return confirmed / interacted;
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! ConfirmationStats) return false;
    return totalCheckIns == other.totalCheckIns &&
        confirmed == other.confirmed &&
        corrected == other.corrected &&
        skipped == other.skipped;
  }

  @override
  int get hashCode =>
      Object.hash(totalCheckIns, confirmed, corrected, skipped);
}
