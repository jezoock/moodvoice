import 'dart:async';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_client/moodvoice_client.dart';
import 'package:moodvoice_flutter/features/check_in/data/cloud_processing_service.dart';

class _MockCloudCheckInApi implements CloudCheckInApi {
  CloudEmotionResult? resultToReturn;
  Object? errorToThrow;
  Duration? delay;
  ByteData? lastAudioData;
  int? lastDurationMs;
  int callCount = 0;

  @override
  Future<CloudEmotionResult> analyzeVoice(
    ByteData audioData,
    int durationMs,
  ) async {
    callCount++;
    lastAudioData = audioData;
    lastDurationMs = durationMs;

    if (delay != null) {
      await Future<void>.delayed(delay!);
    }

    if (errorToThrow != null) {
      throw errorToThrow!;
    }

    return resultToReturn!;
  }
}

void main() {
  late _MockCloudCheckInApi mockApi;
  late CloudProcessingService service;
  late String testAudioPath;

  setUp(() async {
    mockApi = _MockCloudCheckInApi();
    service = CloudProcessingService(api: mockApi);

    // Create a temporary test audio file
    final tempDir = await Directory.systemTemp.createTemp('cloud_test_');
    testAudioPath = '${tempDir.path}/test_audio.m4a';
    await File(testAudioPath).writeAsBytes(List.filled(256, 0));
  });

  tearDown(() async {
    // Cleanup temp files if they still exist
    try {
      final file = File(testAudioPath);
      if (await file.exists()) {
        await file.delete();
      }
      final dir = Directory(File(testAudioPath).parent.path);
      if (await dir.exists()) {
        await dir.delete(recursive: true);
      }
    } on Object {
      // Ignore cleanup errors
    }
  });

  CloudEmotionResult createTestCloudResult({
    String primaryEmotion = 'calm',
    double confidence = 0.85,
    Map<String, double>? allEmotions,
    int processingTimeMs = 500,
    List<String> secondaryEmotions = const [],
    String intensity = 'strong',
  }) {
    return CloudEmotionResult(
      primaryEmotion: primaryEmotion,
      confidence: confidence,
      allEmotions: allEmotions ?? {primaryEmotion: confidence},
      processingTimeMs: processingTimeMs,
      secondaryEmotions: secondaryEmotions,
      intensity: intensity,
    );
  }

  group('CloudProcessingService', () {
    test('processAudio returns CheckInResult from cloud response', () async {
      mockApi.resultToReturn = createTestCloudResult();

      final result = await service.processAudio(testAudioPath, 5000);

      expect(result.emotionDetected, equals('calm'));
      expect(result.processingType, equals('cloud'));
      expect(result.durationMs, equals(5000));
      expect(result.readinessScore, equals(7)); // calm = 7
    });

    test('processAudio maps emotion to correct readiness score', () async {
      mockApi.resultToReturn =
          createTestCloudResult(primaryEmotion: 'energized');

      final result = await service.processAudio(testAudioPath, 3000);

      expect(result.readinessScore, equals(9)); // energized = 9
      expect(result.emotionDetected, equals('energized'));
    });

    test('processAudio sets processingType to cloud', () async {
      mockApi.resultToReturn = createTestCloudResult();

      final result = await service.processAudio(testAudioPath, 5000);

      expect(result.processingType, equals('cloud'));
    });

    test('processAudio sends audio data to API', () async {
      mockApi.resultToReturn = createTestCloudResult();

      await service.processAudio(testAudioPath, 5000);

      expect(mockApi.callCount, equals(1));
      expect(mockApi.lastDurationMs, equals(5000));
      expect(mockApi.lastAudioData, isNotNull);
      expect(mockApi.lastAudioData!.lengthInBytes, equals(256));
    });

    test('processAudio deletes audio file after reading', () async {
      mockApi.resultToReturn = createTestCloudResult();

      await service.processAudio(testAudioPath, 5000);

      expect(await File(testAudioPath).exists(), isFalse);
    });

    test('processAudio generates coach response', () async {
      mockApi.resultToReturn = createTestCloudResult();

      final result = await service.processAudio(testAudioPath, 5000);

      expect(result.coachResponse, isNotEmpty);
      expect(result.coachResponse, contains('calm'));
    });

    test('processAudio propagates API errors', () async {
      mockApi.errorToThrow = Exception('Server error');

      expect(
        () => service.processAudio(testAudioPath, 5000),
        throwsException,
      );
    });

    test('processAudio throws on file not found', () async {
      mockApi.resultToReturn = createTestCloudResult();

      expect(
        () => service.processAudio('/nonexistent/audio.m4a', 5000),
        throwsA(isA<FileSystemException>()),
      );
    });

    test('processAudio times out after 4 seconds', () async {
      mockApi.resultToReturn = createTestCloudResult();
      mockApi.delay = const Duration(seconds: 5);

      expect(
        () => service.processAudio(testAudioPath, 5000),
        throwsA(isA<TimeoutException>()),
      );
    });

    test('processAudio maps sad emotion correctly', () async {
      mockApi.resultToReturn = createTestCloudResult(primaryEmotion: 'sad');

      final result = await service.processAudio(testAudioPath, 5000);

      expect(result.readinessScore, equals(2)); // sad = 2
      expect(result.emotionDetected, equals('sad'));
      expect(result.coachResponse.toLowerCase(), contains("i'm hearing"));
    });

    // Story 2.4 — Cloud pipeline nuance fields
    test('processAudio passes secondary emotions from cloud result', () async {
      mockApi.resultToReturn = createTestCloudResult(
        primaryEmotion: 'anxious',
        confidence: 0.8,
        secondaryEmotions: ['stressed', 'tired'],
        intensity: 'strong',
      );

      final result = await service.processAudio(testAudioPath, 5000);
      expect(result.secondaryEmotions, equals(['stressed', 'tired']));
    });

    test('processAudio passes intensity from cloud result', () async {
      mockApi.resultToReturn = createTestCloudResult(
        primaryEmotion: 'calm',
        confidence: 0.6,
        intensity: 'moderate',
      );

      final result = await service.processAudio(testAudioPath, 5000);
      expect(result.intensity, equals('moderate'));
    });

    test('processAudio passes confidence from cloud result', () async {
      mockApi.resultToReturn = createTestCloudResult(
        primaryEmotion: 'calm',
        confidence: 0.78,
        intensity: 'strong',
      );

      final result = await service.processAudio(testAudioPath, 5000);
      expect(result.confidence, equals(0.78));
    });

    test('processAudio handles empty secondary emotions', () async {
      mockApi.resultToReturn = createTestCloudResult(
        primaryEmotion: 'content',
        confidence: 0.9,
        secondaryEmotions: [],
        intensity: 'strong',
      );

      final result = await service.processAudio(testAudioPath, 5000);
      expect(result.secondaryEmotions, isEmpty);
    });
  });
}
