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
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/check_in_result.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';

/// Voice check-in screen phases
enum _CheckInPhase { ready, recording, processing, results }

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
  ConsumerState<VoiceCheckInScreen> createState() =>
      _VoiceCheckInScreenState();
}

class _VoiceCheckInScreenState extends ConsumerState<VoiceCheckInScreen> {
  _CheckInPhase _phase = _CheckInPhase.ready;
  bool _permissionDenied = false;
  CheckInResult? _result;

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
      setState(() => _phase = _CheckInPhase.processing);
    }

    await _processRecording(durationMs);
  }

  Future<void> _processRecording(int durationMs) async {
    try {
      final processor = ref.read(voiceProcessorProvider);
      final state = ref.read(voiceCheckInStateProvider);
      final audioPath = state.session?.audioPath ?? '';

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
      try {
        await ref.read(checkInRepositoryProvider).saveResult(result);
      } on Object {
        // Non-critical: storage failure should not block results display
      }

      if (mounted) {
        setState(() {
          _phase = _CheckInPhase.results;
          _result = result;
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _phase = _CheckInPhase.ready;
        });
        ref
            .read(voiceCheckInStateProvider.notifier)
            .resetState();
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
            'Share how you\'re feeling in your own words',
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
    return Semantics(
      label: 'Analyzing your voice on-device',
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
            const Text(
              'Analyzing your voice...',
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

    return SingleChildScrollView(
      padding: const EdgeInsets.all(AppTheme.spacingLarge),
      child: Column(
        children: [
          const SizedBox(height: AppTheme.spacingMedium),
          ReadinessScoreDisplay(
            score: _result!.readinessScore,
            emotionDetected: _result!.emotionDetected,
            coachResponse: _result!.coachResponse,
          ),
          const SizedBox(height: AppTheme.spacingXLarge),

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

  Widget _buildPermissionDenied() {
    return Semantics(
      label: 'Microphone permission required. MoodVoice needs microphone access to analyze your voice.',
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
