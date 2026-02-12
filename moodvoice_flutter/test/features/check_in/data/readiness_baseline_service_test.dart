import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/readiness_baseline_service.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

/// Mock CheckInRepository for testing baseline service
class MockCheckInRepository implements CheckInRepository {
  List<CheckInResult> _results = [];

  void setResults(List<CheckInResult> results) {
    _results = results;
  }

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async {
    return _results.take(limit).toList();
  }

  @override
  Future<int> saveResult(CheckInResult result) async => 1;

  @override
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async =>
      true;

  @override
  Future<List<CheckInResult>> getAllResults() async => _results;

  @override
  Future<void> deleteAll() async {}

  @override
  Future<double?> getAverageScore({int limit = 7}) async {
    final subset = _results.take(limit).toList();
    if (subset.isEmpty) return null;
    final sum = subset.fold<int>(0, (s, r) => s + r.readinessScore);
    return sum / subset.length;
  }

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

CheckInResult _makeResult(int score, {DateTime? timestamp}) {
  return CheckInResult(
    readinessScore: score,
    emotionDetected: 'calm',
    processingType: 'edge',
    durationMs: 5000,
    timestamp: timestamp ?? DateTime.now().toUtc(),
    coachResponse: 'You seem steady today.',
  );
}

void main() {
  late MockCheckInRepository mockRepo;
  late ReadinessBaselineService service;

  setUp(() {
    mockRepo = MockCheckInRepository();
    service = ReadinessBaselineService(repository: mockRepo);
  });

  group('calculateBaseline', () {
    test('returns null with 0 records', () async {
      mockRepo.setResults([]);
      final baseline = await service.calculateBaseline();
      expect(baseline, isNull);
    });

    test('returns null with 1 record', () async {
      mockRepo.setResults([_makeResult(7)]);
      final baseline = await service.calculateBaseline();
      expect(baseline, isNull);
    });

    test('returns average with 2 records', () async {
      mockRepo.setResults([_makeResult(6), _makeResult(8)]);
      final baseline = await service.calculateBaseline();
      expect(baseline, 7.0);
    });

    test('returns average with 3 records', () async {
      mockRepo.setResults([
        _makeResult(5),
        _makeResult(7),
        _makeResult(9),
      ]);
      final baseline = await service.calculateBaseline();
      expect(baseline, 7.0);
    });

    test('returns average with 7 records (full window)', () async {
      mockRepo.setResults([
        _makeResult(4),
        _makeResult(5),
        _makeResult(6),
        _makeResult(7),
        _makeResult(8),
        _makeResult(9),
        _makeResult(10),
      ]);
      final baseline = await service.calculateBaseline();
      expect(baseline, 7.0);
    });

    test('handles fractional averages', () async {
      mockRepo.setResults([_makeResult(3), _makeResult(4)]);
      final baseline = await service.calculateBaseline();
      expect(baseline, 3.5);
    });
  });

  group('compareToBaseline', () {
    test('returns unknown when no history', () async {
      mockRepo.setResults([]);
      final comparison = await service.compareToBaseline(7);
      expect(comparison.direction, BaselineDirection.unknown);
      expect(comparison.baseline, isNull);
    });

    test('returns above when score is higher than baseline', () async {
      mockRepo.setResults([_makeResult(5), _makeResult(5)]);
      final comparison = await service.compareToBaseline(8);
      expect(comparison.direction, BaselineDirection.above);
      expect(comparison.baseline, 5.0);
      expect(comparison.delta, 3.0);
    });

    test('returns below when score is lower than baseline', () async {
      mockRepo.setResults([_makeResult(8), _makeResult(8)]);
      final comparison = await service.compareToBaseline(4);
      expect(comparison.direction, BaselineDirection.below);
      expect(comparison.baseline, 8.0);
      expect(comparison.delta, -4.0);
    });

    test('returns at when score is close to baseline', () async {
      mockRepo.setResults([_makeResult(7), _makeResult(7)]);
      final comparison = await service.compareToBaseline(7);
      expect(comparison.direction, BaselineDirection.at);
      expect(comparison.baseline, 7.0);
      expect(comparison.delta, 0.0);
    });

    test('returns correct display text for above', () async {
      mockRepo.setResults([_makeResult(5), _makeResult(5)]);
      final comparison = await service.compareToBaseline(8);
      expect(comparison.displayText, 'Higher than your usual 5');
    });

    test('returns correct display text for unknown', () async {
      mockRepo.setResults([_makeResult(5)]);
      final comparison = await service.compareToBaseline(7);
      expect(
        comparison.displayText,
        'Your first check-ins are building your baseline',
      );
    });
  });
}
