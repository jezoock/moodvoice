import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/voice_check_in_state.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/recording_controls.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/voice_waveform.dart';
import 'package:moodvoice_flutter/features/check_in/providers/check_in_providers.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/providers/baseline_providers.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_confirmation_card.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

/// Voice check-in screen phases
enum _CheckInPhase { ready, recording, processing, results, networkError }

/// Main voice check-in screen (Story 2.1, Task 7)
/// Phase flow: Ready → Recording → Processing → Results
/// Per AC: All phases with recording, silence detection, cancel, results
class VoiceCheckInScreen extends ConsumerStatefulWidget {
  const VoiceCheckInScreen({
    required this.onBack,
    super.key,
  });

  final VoidCallback onBack;

  @override
  ConsumerState<VoiceCheckInScreen> createState() => _VoiceCheckInScreenState();
}

class _VoiceCheckInScreenState extends ConsumerState<VoiceCheckInScreen> {
  _CheckInPhase _phase = _CheckInPhase.ready;
  bool _permissionDenied = false;
  CheckInResult? _result;
  String? _lastAudioPath;
  int _lastDurationMs = 0;
  bool _isCloudProcessing = false;
  bool _usedEdgeFallback = false;
  int? _savedResultId;

  Future<void> _startRecording() async {
    final notifier = ref.read(voiceCheckInStateProvider.notifier);
    await notifier.startRecording();

    final state = ref.read(voiceCheckInStateProvider);
    if (state.error != null && state.error!.contains('permission')) {
      if (mounted) {
        setState(() => _permissionDenied = true);
      }
      return;
    }

    if (state.isRecording && mounted) {
      setState(() {
        _phase = _CheckInPhase.recording;
        _permissionDenied = false;
      });
    }
  }

  Future<void> _stopRecording() async {
    final notifier = ref.read(voiceCheckInStateProvider.notifier);
    final state = ref.read(voiceCheckInStateProvider);
    final durationMs = state.recordingDuration.inMilliseconds;

    await notifier.stopRecording();

    if (mounted) {
      // Determine processing type for indicator text
      final prefAsync = ref.read(processingPreferenceProvider);
      final isOnline = ref.read(connectivityProvider);
      final pref = prefAsync.whenOrNull(data: (p) => p);
      _isCloudProcessing =
          pref == ProcessingPreference.cloud && isOnline;
      _usedEdgeFallback = false;

      setState(() => _phase = _CheckInPhase.processing);
    }

    await _processRecording(durationMs);
  }

  Future<void> _processRecording(int durationMs) async {
    try {
      final processor = ref.read(voiceProcessorProvider);
      final state = ref.read(voiceCheckInStateProvider);
      final audioPath = state.session?.audioPath ?? '';
      _lastAudioPath = audioPath;
      _lastDurationMs = durationMs;

      final result = await processor.processVoice(
        audioPath: audioPath,
        processingType: 'edge',
        durationMs: durationMs,
      );

      // Delete audio file after processing (NFR10)
      try {
        final file = File(audioPath);
        if (await file.exists()) {
          await file.delete();
        }
      } on Object {
        // Non-critical: file cleanup failure
      }

      // Save result to encrypted local storage (AC #5)
      int? savedId;
      try {
        savedId = await ref.read(checkInRepositoryProvider).saveResult(result);
      } on Object {
        // Non-critical: storage failure should not block results display
      }

      if (mounted) {
        setState(() {
          _phase = _CheckInPhase.results;
          _result = result;
          _savedResultId = savedId;
        });
      }
    } on SocketException {
      _handleCloudError();
    } on TimeoutException {
      _handleCloudError();
    } on Object catch (e) {
      // Check if it's a network-related error from Serverpod
      if (e.toString().contains('SocketException') ||
          e.toString().contains('Connection')) {
        _handleCloudError();
        return;
      }
      if (mounted) {
        setState(() {
          _phase = _CheckInPhase.ready;
        });
        ref.read(voiceCheckInStateProvider.notifier).resetState();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Processing failed: $e')),
        );
      }
    }
  }

  void _handleCloudError() {
    if (mounted) {
      setState(() {
        _phase = _CheckInPhase.networkError;
      });
    }
  }

  Future<void> _retryCloud() async {
    if (mounted) {
      setState(() => _phase = _CheckInPhase.processing);
    }
    await _processRecording(_lastDurationMs);
  }

  Future<void> _fallbackToEdge() async {
    if (mounted) {
      _usedEdgeFallback = true;
      _isCloudProcessing = false;
      setState(() => _phase = _CheckInPhase.processing);
    }
    try {
      final edgeService = ref.read(edgeProcessingServiceProvider);
      final result = await edgeService.processAudio(
        _lastAudioPath ?? '',
        _lastDurationMs,
      );

      // Save result to encrypted local storage
      int? savedId;
      try {
        savedId = await ref.read(checkInRepositoryProvider).saveResult(result);
      } on Object {
        // Non-critical
      }

      if (mounted) {
        setState(() {
          _phase = _CheckInPhase.results;
          _result = result;
          _savedResultId = savedId;
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() => _phase = _CheckInPhase.ready);
        ref.read(voiceCheckInStateProvider.notifier).resetState();
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('Processing failed: $e')),
        );
      }
    }
  }

  Future<void> _cancelRecording() async {
    final notifier = ref.read(voiceCheckInStateProvider.notifier);
    await notifier.cancelRecording();

    if (mounted) {
      setState(() {
        _phase = _CheckInPhase.ready;
        _permissionDenied = false;
      });
    }
  }

  void _handleBack() {
    if (_phase == _CheckInPhase.recording) {
      _cancelRecording();
    }
    widget.onBack();
  }

  void _handleConfirmation(EmotionConfirmation confirmation) {
    if (_savedResultId != null) {
      ref.read(checkInRepositoryProvider).confirmResult(
            _savedResultId!,
            confirmedEmotion: confirmation.emotion,
            notes: confirmation.notes,
          );
    }
  }

  void _handleDone() {
    ref.read(voiceCheckInStateProvider.notifier).resetState();
    widget.onBack();
  }

  @override
  Widget build(BuildContext context) {
    final checkInState = ref.watch(voiceCheckInStateProvider);

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Back button
            Padding(
              padding: const EdgeInsets.fromLTRB(8, 8, 16, 0),
              child: Row(
                children: [
                  IconButton(
                    onPressed: _handleBack,
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.textSecondary,
                    ),
                    tooltip: 'Back',
                    style: IconButton.styleFrom(
                      minimumSize: const Size(
                        AppTheme.minTouchTarget,
                        AppTheme.minTouchTarget,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Main content
            Expanded(
              child: _buildPhaseContent(checkInState),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseContent(VoiceCheckInState checkInState) {
    if (_permissionDenied) {
      return _buildPermissionDenied();
    }

    return switch (_phase) {
      _CheckInPhase.ready => _buildReadyContent(),
      _CheckInPhase.recording => _buildRecordingContent(checkInState),
      _CheckInPhase.processing => _buildProcessingContent(),
      _CheckInPhase.results => _buildResultsContent(),
      _CheckInPhase.networkError => _buildNetworkError(),
    };
  }

  Widget _buildReadyContent() {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          const Text(
            'Ready when you are',
            style: AppTypography.titleLarge,
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            "Share how you're feeling in your own words",
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: AppTheme.spacingXLarge),

          // Mic button
          Semantics(
            label: 'Start recording',
            button: true,
            child: GestureDetector(
              key: const Key('start_recording_button'),
              onTap: _startRecording,
              child: Container(
                width: 80,
                height: 80,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: AppColors.primary,
                  boxShadow: [
                    BoxShadow(
                      color: AppColors.primary.withAlpha(76),
                      blurRadius: 16,
                      spreadRadius: 2,
                    ),
                    const BoxShadow(
                      color: AppColors.shadowDark,
                      offset: Offset(4, 4),
                      blurRadius: 8,
                    ),
                  ],
                ),
                child: const Icon(
                  Icons.mic,
                  color: AppColors.textPrimary,
                  size: 36,
                ),
              ),
            ),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          Text(
            'Tap to begin',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildRecordingContent(VoiceCheckInState checkInState) {
    return Center(
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          VoiceWaveform(
            amplitude: checkInState.amplitude,
            recordingDuration: checkInState.recordingDuration,
            silenceDetected: checkInState.silenceDetected,
          ),
          const SizedBox(height: AppTheme.spacingXLarge),
          RecordingControls(
            silenceDetected: checkInState.silenceDetected,
            onStop: _stopRecording,
            onCancel: _cancelRecording,
          ),
        ],
      ),
    );
  }

  Widget _buildProcessingContent() {
    final title = _isCloudProcessing
        ? 'Processing on server...'
        : 'Analyzing on-device...';
    final semanticsLabel = _isCloudProcessing
        ? 'Processing your voice on server'
        : 'Analyzing your voice on-device';

    return Semantics(
      label: semanticsLabel,
      liveRegion: true,
      child: Center(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            const SizedBox(
              width: 48,
              height: 48,
              child: CircularProgressIndicator(
                strokeWidth: 3,
                color: AppColors.primary,
              ),
            ),
            const SizedBox(height: AppTheme.spacingLarge),
            Text(
              title,
              style: AppTypography.titleLarge,
            ),
            const SizedBox(height: AppTheme.spacingSmall),
            Text(
              'This will only take a moment',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildResultsContent() {
    if (_result == null) return const SizedBox.shrink();

    // Watch baseline comparison (Story 2.6) — non-blocking, score shows immediately
    final baselineAsync =
        ref.watch(baselineComparisonProvider(_result!.readinessScore));
    final baselineComparison = baselineAsync.whenOrNull(data: (c) => c);

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLarge),
      child: Column(
        children: [
          if (_usedEdgeFallback)
            Padding(
              padding: const EdgeInsets.only(bottom: AppTheme.spacingSmall),
              child: Text(
                'Processed on-device (offline)',
                style: AppTypography.bodySmall.copyWith(
                  color: AppColors.textTertiary,
                ),
              ),
            ),
          const SizedBox(height: AppTheme.spacingMedium),
          ReadinessScoreDisplay(
            score: _result!.readinessScore,
            emotionDetected: _result!.emotionDetected,
            coachResponse: _result!.coachResponse,
            secondaryEmotions: _result!.secondaryEmotions,
            intensity: _result!.intensity,
            confidence: _result!.confidence,
            baseline: baselineComparison?.baseline,
            baselineDirection:
                baselineComparison?.direction ?? BaselineDirection.unknown,
            baselineDisplayText: baselineComparison?.displayText,
            toneThemeData:
                ToneThemeData.fromToneLevel(_result!.toneLevel),
          ),
          const SizedBox(height: AppTheme.spacingLarge),

          // Emotion confirmation card (Story 2.5)
          EmotionConfirmationCard(
            detectedEmotion: _result!.emotionDetected,
            secondaryEmotions: _result!.secondaryEmotions,
            onConfirmed: _handleConfirmation,
            onSkipped: () {},
          ),
          const SizedBox(height: AppTheme.spacingLarge),

          // Done button
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _handleDone,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
                ),
              ),
              child: const Text(
                'Done',
                style: AppTypography.buttonLarge,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildNetworkError() {
    return Semantics(
      label: 'Connection lost. You can try edge processing or try again.',
      liveRegion: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.cloud_off,
                color: AppColors.textSecondary,
                size: 48,
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              const Text(
                'Connection lost',
                style: AppTypography.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Text(
                'Switch to edge processing or try again?',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingLarge),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton(
                  key: const Key('try_edge_button'),
                  onPressed: _fallbackToEdge,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    minimumSize: const Size(double.infinity, 48),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMedium),
                    ),
                  ),
                  child: const Text(
                    'Try edge processing',
                    style: AppTypography.buttonLarge,
                  ),
                ),
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              SizedBox(
                width: double.infinity,
                child: OutlinedButton(
                  key: const Key('try_again_button'),
                  onPressed: _retryCloud,
                  style: OutlinedButton.styleFrom(
                    foregroundColor: AppColors.textPrimary,
                    minimumSize: const Size(double.infinity, 48),
                    side: const BorderSide(color: AppColors.textSecondary),
                    shape: RoundedRectangleBorder(
                      borderRadius:
                          BorderRadius.circular(AppTheme.radiusMedium),
                    ),
                  ),
                  child: const Text(
                    'Try again',
                    style: AppTypography.buttonLarge,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildPermissionDenied() {
    return Semantics(
      label:
          'Microphone permission required. MoodVoice needs microphone access to analyze your voice.',
      liveRegion: true,
      child: Center(
        child: Padding(
          padding: const EdgeInsets.all(AppTheme.spacingLarge),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(
                Icons.mic_off,
                color: AppColors.textSecondary,
                size: 48,
              ),
              const SizedBox(height: AppTheme.spacingMedium),
              const Text(
                'Microphone access is needed',
                style: AppTypography.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Text(
                "MoodVoice needs microphone access to analyze your voice and understand how you're feeling.",
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
