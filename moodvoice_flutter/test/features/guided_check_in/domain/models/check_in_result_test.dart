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

    // Story 2.4 — Nuance fields
    group('nuance fields (Story 2.4)', () {
      test('defaults secondaryEmotions to empty list', () {
        expect(result.secondaryEmotions, isEmpty);
      });

      test('defaults intensity to moderate', () {
        expect(result.intensity, equals('moderate'));
      });

      test('defaults confidence to 0.7', () {
        expect(result.confidence, equals(0.7));
      });

      test('creates with nuance fields', () {
        final nuanced = CheckInResult(
          readinessScore: 4,
          emotionDetected: 'anxious',
          processingType: 'edge',
          durationMs: 12000,
          timestamp: DateTime.utc(2026, 2, 10),
          coachResponse: 'Some response',
          secondaryEmotions: ['stressed', 'tired'],
          intensity: 'strong',
          confidence: 0.82,
        );
        expect(nuanced.secondaryEmotions, equals(['stressed', 'tired']));
        expect(nuanced.intensity, equals('strong'));
        expect(nuanced.confidence, equals(0.82));
      });

      test('factory now() accepts nuance fields', () {
        final now = CheckInResult.now(
          readinessScore: 5,
          emotionDetected: 'mixed',
          processingType: 'cloud',
          durationMs: 20000,
          coachResponse: 'Test',
          secondaryEmotions: ['tired'],
          intensity: 'mild',
          confidence: 0.45,
        );
        expect(now.secondaryEmotions, equals(['tired']));
        expect(now.intensity, equals('mild'));
        expect(now.confidence, equals(0.45));
      });

      test('copyWith updates nuance fields', () {
        final updated = result.copyWith(
          secondaryEmotions: ['content'],
          intensity: 'strong',
          confidence: 0.9,
        );
        expect(updated.secondaryEmotions, equals(['content']));
        expect(updated.intensity, equals('strong'));
        expect(updated.confidence, equals(0.9));
        // original unchanged
        expect(result.secondaryEmotions, isEmpty);
      });

      test('toJson includes nuance fields', () {
        final nuanced = result.copyWith(
          secondaryEmotions: ['stressed', 'tired'],
          intensity: 'strong',
          confidence: 0.85,
        );
        final json = nuanced.toJson();
        expect(json['secondaryEmotions'], equals(['stressed', 'tired']));
        expect(json['intensity'], equals('strong'));
        expect(json['confidence'], equals(0.85));
      });

      test('fromJson roundtrip with nuance fields', () {
        final nuanced = result.copyWith(
          secondaryEmotions: ['stressed'],
          intensity: 'mild',
          confidence: 0.4,
        );
        final json = nuanced.toJson();
        final restored = CheckInResult.fromJson(json);
        expect(restored, equals(nuanced));
      });

      test('fromJson handles missing nuance fields (backward compat)', () {
        final json = {
          'readinessScore': 7,
          'emotionDetected': 'calm',
          'processingType': 'edge',
          'durationMs': 15000,
          'timestamp': '2026-02-08T14:30:00.000Z',
          'coachResponse': "I'm hearing a steady energy today.",
        };
        final restored = CheckInResult.fromJson(json);
        expect(restored.secondaryEmotions, isEmpty);
        expect(restored.intensity, equals('moderate'));
        expect(restored.confidence, equals(0.7));
      });

      test('equality considers nuance fields', () {
        final a = result.copyWith(
          secondaryEmotions: ['stressed'],
          intensity: 'strong',
          confidence: 0.8,
        );
        final b = result.copyWith(
          secondaryEmotions: ['stressed'],
          intensity: 'strong',
          confidence: 0.8,
        );
        expect(a, equals(b));
      });

      test('inequality when nuance fields differ', () {
        final a = result.copyWith(
          secondaryEmotions: ['stressed'],
        );
        final b = result.copyWith(
          secondaryEmotions: ['tired'],
        );
        expect(a, isNot(equals(b)));
      });

      test('secondaryEmotionsJson encodes correctly', () {
        final nuanced = result.copyWith(
          secondaryEmotions: ['stressed', 'tired'],
        );
        expect(
          nuanced.secondaryEmotionsJson,
          equals('["stressed","tired"]'),
        );
      });
    });

    // Story 2.5 — Confirmation fields
    group('confirmation fields (Story 2.5)', () {
      test('defaults confirmedEmotion to null', () {
        expect(result.confirmedEmotion, isNull);
      });

      test('defaults isConfirmed to false', () {
        expect(result.isConfirmed, isFalse);
      });

      test('defaults wasCorrected to false', () {
        expect(result.wasCorrected, isFalse);
      });

      test('defaults userNotes to null', () {
        expect(result.userNotes, isNull);
      });

      test('creates with confirmation fields', () {
        final confirmed = CheckInResult(
          readinessScore: 7,
          emotionDetected: 'calm',
          processingType: 'edge',
          durationMs: 15000,
          timestamp: DateTime.utc(2026, 2, 10),
          coachResponse: 'Test',
          confirmedEmotion: 'calm',
          isConfirmed: true,
          wasCorrected: false,
          userNotes: 'Feeling pretty good today',
        );
        expect(confirmed.confirmedEmotion, equals('calm'));
        expect(confirmed.isConfirmed, isTrue);
        expect(confirmed.wasCorrected, isFalse);
        expect(confirmed.userNotes, equals('Feeling pretty good today'));
      });

      test('copyWith updates confirmation fields', () {
        final updated = result.copyWith(
          confirmedEmotion: 'anxious',
          isConfirmed: true,
          wasCorrected: true,
          userNotes: 'Actually feeling anxious',
        );
        expect(updated.confirmedEmotion, equals('anxious'));
        expect(updated.isConfirmed, isTrue);
        expect(updated.wasCorrected, isTrue);
        expect(updated.userNotes, equals('Actually feeling anxious'));
        // Original unchanged
        expect(result.confirmedEmotion, isNull);
        expect(result.isConfirmed, isFalse);
      });

      test('toJson includes confirmation fields', () {
        final confirmed = result.copyWith(
          confirmedEmotion: 'stressed',
          isConfirmed: true,
          wasCorrected: true,
          userNotes: 'Note',
        );
        final json = confirmed.toJson();
        expect(json['confirmedEmotion'], equals('stressed'));
        expect(json['isConfirmed'], isTrue);
        expect(json['wasCorrected'], isTrue);
        expect(json['userNotes'], equals('Note'));
      });

      test('toJson excludes null confirmation fields', () {
        final json = result.toJson();
        expect(json.containsKey('confirmedEmotion'), isFalse);
        expect(json.containsKey('userNotes'), isFalse);
        expect(json['isConfirmed'], isFalse);
        expect(json['wasCorrected'], isFalse);
      });

      test('fromJson roundtrip with confirmation fields', () {
        final confirmed = result.copyWith(
          confirmedEmotion: 'tired',
          isConfirmed: true,
          wasCorrected: true,
          userNotes: 'Long day',
        );
        final json = confirmed.toJson();
        final restored = CheckInResult.fromJson(json);
        expect(restored, equals(confirmed));
      });

      test('fromJson handles missing confirmation fields (backward compat)',
          () {
        final json = {
          'readinessScore': 7,
          'emotionDetected': 'calm',
          'processingType': 'edge',
          'durationMs': 15000,
          'timestamp': '2026-02-08T14:30:00.000Z',
          'coachResponse': "I'm hearing a steady energy today.",
        };
        final restored = CheckInResult.fromJson(json);
        expect(restored.confirmedEmotion, isNull);
        expect(restored.isConfirmed, isFalse);
        expect(restored.wasCorrected, isFalse);
        expect(restored.userNotes, isNull);
      });

      test('equality considers confirmation fields', () {
        final a = result.copyWith(
          confirmedEmotion: 'calm',
          isConfirmed: true,
        );
        final b = result.copyWith(
          confirmedEmotion: 'calm',
          isConfirmed: true,
        );
        expect(a, equals(b));
      });

      test('inequality when confirmation fields differ', () {
        final a = result.copyWith(
          confirmedEmotion: 'calm',
          isConfirmed: true,
        );
        final b = result.copyWith(
          confirmedEmotion: 'anxious',
          isConfirmed: true,
          wasCorrected: true,
        );
        expect(a, isNot(equals(b)));
      });
    });

    group('applyConfirmation (Story 2.5)', () {
      test('confirms same emotion sets isConfirmed true, wasCorrected false',
          () {
        final confirmed = result.applyConfirmation(emotion: 'calm');
        expect(confirmed.confirmedEmotion, equals('calm'));
        expect(confirmed.isConfirmed, isTrue);
        expect(confirmed.wasCorrected, isFalse);
        expect(confirmed.userNotes, isNull);
      });

      test('correcting emotion sets wasCorrected true', () {
        final corrected = result.applyConfirmation(emotion: 'anxious');
        expect(corrected.confirmedEmotion, equals('anxious'));
        expect(corrected.isConfirmed, isTrue);
        expect(corrected.wasCorrected, isTrue);
      });

      test('includes notes when provided', () {
        final confirmed =
            result.applyConfirmation(emotion: 'calm', notes: 'A note');
        expect(confirmed.userNotes, equals('A note'));
      });

      test('preserves all other fields', () {
        final confirmed = result.applyConfirmation(emotion: 'calm');
        expect(confirmed.readinessScore, equals(result.readinessScore));
        expect(confirmed.emotionDetected, equals(result.emotionDetected));
        expect(confirmed.processingType, equals(result.processingType));
        expect(confirmed.durationMs, equals(result.durationMs));
        expect(confirmed.timestamp, equals(result.timestamp));
        expect(confirmed.coachResponse, equals(result.coachResponse));
        expect(
            confirmed.secondaryEmotions, equals(result.secondaryEmotions));
        expect(confirmed.intensity, equals(result.intensity));
        expect(confirmed.confidence, equals(result.confidence));
      });

      test('empty notes stored as null', () {
        final confirmed =
            result.applyConfirmation(emotion: 'calm', notes: '');
        expect(confirmed.userNotes, isNull);
      });

      test('applyConfirmation roundtrip through JSON', () {
        final confirmed = result.applyConfirmation(
          emotion: 'stressed',
          notes: 'Work was tough',
        );
        final json = confirmed.toJson();
        final restored = CheckInResult.fromJson(json);
        expect(restored.confirmedEmotion, equals('stressed'));
        expect(restored.isConfirmed, isTrue);
        expect(restored.wasCorrected, isTrue);
        expect(restored.userNotes, equals('Work was tough'));
      });
    });
  });
}
