import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';

void main() {
  group('CheckInResult', () {
    late CheckInResult result;

    setUp(() {
      result = CheckInResult(
        readinessScore: 7,
        emotionDetected: 'calm',
        processingType: 'edge',
        durationMs: 15000,
        timestamp: DateTime.utc(2026, 2, 8, 14, 30),
        coachResponse: "I'm hearing a steady energy today.",
      );
    });

    group('construction', () {
      test('creates instance with required fields', () {
        expect(result.readinessScore, equals(7));
        expect(result.emotionDetected, equals('calm'));
        expect(result.processingType, equals('edge'));
        expect(result.durationMs, equals(15000));
        expect(result.timestamp, equals(DateTime.utc(2026, 2, 8, 14, 30)));
        expect(
          result.coachResponse,
          equals("I'm hearing a steady energy today."),
        );
      });

      test('factory now() creates result with current UTC time', () {
        final now = CheckInResult.now(
          readinessScore: 5,
          emotionDetected: 'mixed',
          processingType: 'cloud',
          durationMs: 20000,
          coachResponse: 'Some mixed signals.',
        );

        expect(now.readinessScore, equals(5));
        expect(now.emotionDetected, equals('mixed'));
        expect(now.processingType, equals('cloud'));
        expect(now.durationMs, equals(20000));
        expect(now.coachResponse, equals('Some mixed signals.'));
        // Timestamp should be recent UTC
        expect(now.timestamp.isUtc, isTrue);
        expect(
          now.timestamp.difference(DateTime.now().toUtc()).inSeconds.abs(),
          lessThan(5),
        );
      });
    });

    group('score validation', () {
      test('readinessScore must be between 1 and 10', () {
        expect(
          () => CheckInResult(
            readinessScore: 0,
            emotionDetected: 'calm',
            processingType: 'edge',
            durationMs: 1000,
            timestamp: DateTime.now().toUtc(),
            coachResponse: 'test',
          ),
          throwsA(isA<ArgumentError>()),
        );

        expect(
          () => CheckInResult(
            readinessScore: 11,
            emotionDetected: 'calm',
            processingType: 'edge',
            durationMs: 1000,
            timestamp: DateTime.now().toUtc(),
            coachResponse: 'test',
          ),
          throwsA(isA<ArgumentError>()),
        );
      });

      test('score of 1 is valid', () {
        final r = CheckInResult(
          readinessScore: 1,
          emotionDetected: 'sad',
          processingType: 'edge',
          durationMs: 1000,
          timestamp: DateTime.now().toUtc(),
          coachResponse: 'test',
        );
        expect(r.readinessScore, equals(1));
      });

      test('score of 10 is valid', () {
        final r = CheckInResult(
          readinessScore: 10,
          emotionDetected: 'happy',
          processingType: 'edge',
          durationMs: 1000,
          timestamp: DateTime.now().toUtc(),
          coachResponse: 'test',
        );
        expect(r.readinessScore, equals(10));
      });
    });

    group('toneLevel', () {
      test('returns standard for scores 6-10', () {
        for (var score = 6; score <= 10; score++) {
          final r = result.copyWith(readinessScore: score);
          expect(r.toneLevel, equals('standard'), reason: 'Score $score');
        }
      });

      test('returns neutral for scores 3-5', () {
        for (var score = 3; score <= 5; score++) {
          final r = result.copyWith(readinessScore: score);
          expect(r.toneLevel, equals('neutral'), reason: 'Score $score');
        }
      });

      test('returns clinical for scores 1-2', () {
        for (var score = 1; score <= 2; score++) {
          final r = result.copyWith(readinessScore: score);
          expect(r.toneLevel, equals('clinical'), reason: 'Score $score');
        }
      });
    });

    group('scoreLabel', () {
      test('returns appropriate label for high scores', () {
        final r = result.copyWith(readinessScore: 8);
        expect(r.scoreLabel, isNotEmpty);
      });

      test('returns appropriate label for mid scores', () {
        final r = result.copyWith(readinessScore: 4);
        expect(r.scoreLabel, isNotEmpty);
      });

      test('returns appropriate label for low scores', () {
        final r = result.copyWith(readinessScore: 1);
        expect(r.scoreLabel, isNotEmpty);
      });
    });

    group('formattedDuration', () {
      test('formats seconds correctly', () {
        final r = result.copyWith(durationMs: 30000);
        expect(r.formattedDuration, equals('30s'));
      });

      test('formats minutes and seconds', () {
        final r = result.copyWith(durationMs: 65000);
        expect(r.formattedDuration, equals('1m 5s'));
      });

      test('formats short durations', () {
        final r = result.copyWith(durationMs: 5000);
        expect(r.formattedDuration, equals('5s'));
      });
    });

    group('copyWith', () {
      test('creates copy with modified readinessScore', () {
        final copy = result.copyWith(readinessScore: 3);
        expect(copy.readinessScore, equals(3));
        expect(copy.emotionDetected, equals(result.emotionDetected));
        expect(copy.processingType, equals(result.processingType));
      });

      test('creates copy with modified emotionDetected', () {
        final copy = result.copyWith(emotionDetected: 'anxious');
        expect(copy.emotionDetected, equals('anxious'));
        expect(copy.readinessScore, equals(result.readinessScore));
      });

      test('creates copy with no changes returns equal object', () {
        final copy = result.copyWith();
        expect(copy, equals(result));
      });
    });

    group('JSON serialization', () {
      test('toJson produces valid map', () {
        final json = result.toJson();
        expect(json['readinessScore'], equals(7));
        expect(json['emotionDetected'], equals('calm'));
        expect(json['processingType'], equals('edge'));
        expect(json['durationMs'], equals(15000));
        expect(json['timestamp'], equals('2026-02-08T14:30:00.000Z'));
        expect(
          json['coachResponse'],
          equals("I'm hearing a steady energy today."),
        );
      });

      test('fromJson recreates equivalent object', () {
        final json = result.toJson();
        final restored = CheckInResult.fromJson(json);
        expect(restored, equals(result));
      });

      test('round-trip through JSON string', () {
        final jsonString = jsonEncode(result.toJson());
        final map = jsonDecode(jsonString) as Map<String, dynamic>;
        final restored = CheckInResult.fromJson(map);
        expect(restored, equals(result));
      });
    });

    group('equality', () {
      test('equal objects are equal', () {
        final other = CheckInResult(
          readinessScore: 7,
          emotionDetected: 'calm',
          processingType: 'edge',
          durationMs: 15000,
          timestamp: DateTime.utc(2026, 2, 8, 14, 30),
          coachResponse: "I'm hearing a steady energy today.",
        );
        expect(result, equals(other));
        expect(result.hashCode, equals(other.hashCode));
      });

      test('different readinessScore are not equal', () {
        final other = result.copyWith(readinessScore: 3);
        expect(result, isNot(equals(other)));
      });

      test('different emotionDetected are not equal', () {
        final other = result.copyWith(emotionDetected: 'sad');
        expect(result, isNot(equals(other)));
      });
    });

    group('toString', () {
      test('produces readable string', () {
        final str = result.toString();
        expect(str, contains('CheckInResult'));
        expect(str, contains('7'));
        expect(str, contains('calm'));
      });
    });
  });
}
