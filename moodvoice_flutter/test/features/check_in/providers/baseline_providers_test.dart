import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/readiness_baseline_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/providers/baseline_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Mock repository for provider tests
class _MockCheckInRepository implements CheckInRepository {
  final List<CheckInResult> results;
  _MockCheckInRepository(this.results);

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async {
    return results.take(limit).toList();
  }

  @override
  Future<int> saveResult(CheckInResult result) async => 1;
  @override
  Future<bool> confirmResult(int id,
          {required String confirmedEmotion, String? notes}) async =>
      true;
  @override
  Future<List<CheckInResult>> getAllResults() async => results;
  @override
  Future<void> deleteAll() async {}
  @override
  Future<double?> getAverageScore({int limit = 7}) async {
    final subset = results.take(limit).toList();
    if (subset.isEmpty) return null;
    final sum = subset.fold<int>(0, (s, r) => s + r.readinessScore);
    return sum / subset.length;
  }

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

CheckInResult _makeResult(int score) {
  return CheckInResult(
    readinessScore: score,
    emotionDetected: 'calm',
    processingType: 'edge',
    durationMs: 5000,
    timestamp: DateTime.now().toUtc(),
    coachResponse: 'Response',
  );
}

void main() {
  group('readinessBaselineServiceProvider', () {
    test('creates service from repository', () {
      final mockRepo = _MockCheckInRepository([]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(readinessBaselineServiceProvider);
      expect(service, isA<ReadinessBaselineService>());
    });
  });

  group('baselineComparisonProvider', () {
    test('returns unknown when no history', () async {
      final mockRepo = _MockCheckInRepository([]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      // Trigger the provider
      container.read(baselineComparisonProvider(7));
      // Let async complete
      await Future<void>.delayed(Duration.zero);

      final result = container.read(baselineComparisonProvider(7));
      expect(result.value, isNotNull);
      expect(result.value!.direction, BaselineDirection.unknown);
    });

    test('returns above when score is higher than baseline', () async {
      final mockRepo = _MockCheckInRepository([
        _makeResult(5),
        _makeResult(5),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(baselineComparisonProvider(8));
      await Future<void>.delayed(Duration.zero);

      final result = container.read(baselineComparisonProvider(8));
      expect(result.value!.direction, BaselineDirection.above);
      expect(result.value!.baseline, 5.0);
    });

    test('returns below when score is lower than baseline', () async {
      final mockRepo = _MockCheckInRepository([
        _makeResult(8),
        _makeResult(8),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(baselineComparisonProvider(3));
      await Future<void>.delayed(Duration.zero);

      final result = container.read(baselineComparisonProvider(3));
      expect(result.value!.direction, BaselineDirection.below);
    });

    test('returns at when score is close to baseline', () async {
      final mockRepo = _MockCheckInRepository([
        _makeResult(7),
        _makeResult(7),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(baselineComparisonProvider(7));
      await Future<void>.delayed(Duration.zero);

      final result = container.read(baselineComparisonProvider(7));
      expect(result.value!.direction, BaselineDirection.at);
    });

    test('provides display text', () async {
      final mockRepo = _MockCheckInRepository([
        _makeResult(6),
        _makeResult(6),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(baselineComparisonProvider(9));
      await Future<void>.delayed(Duration.zero);

      final result = container.read(baselineComparisonProvider(9));
      expect(result.value!.displayText, 'Higher than your usual 6');
    });

    test('handles different scores via family parameter', () async {
      final mockRepo = _MockCheckInRepository([
        _makeResult(5),
        _makeResult(5),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      container.read(baselineComparisonProvider(8));
      container.read(baselineComparisonProvider(3));
      await Future<void>.delayed(Duration.zero);

      final above = container.read(baselineComparisonProvider(8));
      final below = container.read(baselineComparisonProvider(3));
      expect(above.value!.direction, BaselineDirection.above);
      expect(below.value!.direction, BaselineDirection.below);
    });

    test('is loading initially', () {
      final mockRepo = _MockCheckInRepository([
        _makeResult(7),
        _makeResult(7),
      ]);
      final container = ProviderContainer(
        overrides: [
          checkInRepositoryProvider.overrideWithValue(mockRepo),
        ],
      );
      addTearDown(container.dispose);

      final result = container.read(baselineComparisonProvider(7));
      expect(result.isLoading, isTrue);
    });
  });
}
