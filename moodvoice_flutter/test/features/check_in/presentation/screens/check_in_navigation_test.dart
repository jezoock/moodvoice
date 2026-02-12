import 'dart:math';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/features/check_in/data/check_in_repository.dart';
import 'package:moodvoice_flutter/features/check_in/data/voice_check_in_service.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/data/voice_processing_service.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';
import 'package:moodvoice_flutter/routing/app_router.dart';

class MockVoiceCaptureDelegate implements VoiceCaptureDelegate {
  bool permissionGranted = true;
  bool recording = false;
  String? recordingPath;
  double currentAmplitude = 0;
  final List<String> deletedPaths = [];

  @override
  Future<bool> hasPermission() async => permissionGranted;

  @override
  Future<String> startRecording() async {
    recording = true;
    recordingPath = '/tmp/nav_test.m4a';
    return recordingPath!;
  }

  @override
  Future<String?> stopRecording() async {
    recording = false;
    return recordingPath;
  }

  @override
  Future<double> getAmplitude() async => currentAmplitude;

  @override
  Future<bool> isRecording() async => recording;

  @override
  Future<void> deleteRecording(String path) async {
    deletedPaths.add(path);
  }
}

class _MockCheckInRepository implements CheckInRepository {
  @override
  Future<int> saveResult(CheckInResult result) async => 1;

  @override
  Future<List<CheckInResult>> getRecentResults({int limit = 7}) async => [];

  @override
  Future<List<CheckInResult>> getAllResults() async => [];

  @override
  Future<void> deleteAll() async {}

  @override
  Future<double?> getAverageScore({int limit = 7}) async => null;

  @override
  Future<bool> confirmResult(
    int checkInId, {
    required String confirmedEmotion,
    String? notes,
  }) async => true;

  @override
  Future<Map<String, int>> getToneLevelDistribution() async => {};
}

class _MockVoiceProcessor implements VoiceProcessor {
  _MockVoiceProcessor(this._service);
  final VoiceProcessingService _service;

  @override
  Future<CheckInResult> processVoice({
    required String audioPath,
    required String processingType,
    required int durationMs,
  }) {
    return _service.processVoice(
      audioPath: audioPath,
      processingType: processingType,
      durationMs: durationMs,
    );
  }
}

void main() {
  group('Check-In Navigation', () {
    testWidgets('AppRoutes.checkIn is defined as /check-in', (tester) async {
      expect(AppRoutes.checkIn, equals('/check-in'));
    });

    testWidgets('/check-in route renders VoiceCheckInScreen', (tester) async {
      final mockDelegate = MockVoiceCaptureDelegate();
      final service = VoiceCheckInService(delegate: mockDelegate);
      final processingService = VoiceProcessingService(
        simulateDelay: false,
        random: Random(42),
      );

      final router = GoRouter(
        initialLocation: '/check-in',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/check-in',
            builder: (context, state) => VoiceCheckInScreen(
              onBack: () => GoRouter.of(context).go('/'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessingServiceProvider.overrideWithValue(processingService),
            voiceProcessorProvider
                .overrideWithValue(_MockVoiceProcessor(processingService)),
            checkInRepositoryProvider
                .overrideWithValue(_MockCheckInRepository()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );

      // Should show the ready phase of VoiceCheckInScreen
      expect(find.text('Ready when you are'), findsOneWidget);
    });

    testWidgets('back navigation returns to home', (tester) async {
      final mockDelegate = MockVoiceCaptureDelegate();
      final service = VoiceCheckInService(delegate: mockDelegate);
      final processingService = VoiceProcessingService(
        simulateDelay: false,
        random: Random(42),
      );

      final router = GoRouter(
        initialLocation: '/check-in',
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => const Scaffold(body: Text('Home')),
          ),
          GoRoute(
            path: '/check-in',
            builder: (context, state) => VoiceCheckInScreen(
              onBack: () => GoRouter.of(context).go('/'),
            ),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            voiceCheckInServiceProvider.overrideWithValue(service),
            voiceProcessingServiceProvider.overrideWithValue(processingService),
            voiceProcessorProvider
                .overrideWithValue(_MockVoiceProcessor(processingService)),
            checkInRepositoryProvider
                .overrideWithValue(_MockCheckInRepository()),
          ],
          child: MaterialApp.router(
            routerConfig: router,
          ),
        ),
      );

      // Tap back button
      await tester.tap(find.byIcon(Icons.arrow_back));
      await tester.pumpAndSettle();

      // Should navigate to home
      expect(find.text('Home'), findsOneWidget);
    });
  });
}
