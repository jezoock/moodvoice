import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/guided_check_in/domain/models/guided_check_in_state.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_confirmation_card.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/baseline_comparison.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/tone_theme_data.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/readiness_score_display.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/tutorial_overlay.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/widgets/voice_capture_widget.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/guided_check_in_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_capture_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/voice_processing_providers.dart';

/// Main guided check-in screen with phase flow (Story 1.8, Task 7)
/// Phase flow: Tutorial → Permission → Recording → Processing → Results → Completion
class GuidedCheckInScreen extends ConsumerStatefulWidget {
  const GuidedCheckInScreen({
    required this.onBack,
    required this.onComplete,
    super.key,
  });

  final VoidCallback onBack;
  final VoidCallback onComplete;

  @override
  ConsumerState<GuidedCheckInScreen> createState() =>
      _GuidedCheckInScreenState();
}

class _GuidedCheckInScreenState extends ConsumerState<GuidedCheckInScreen> {
  GuidedCheckInState _state = const GuidedCheckInState();
  Timer? _durationTimer;
  String? _currentAudioPath;

  @override
  void dispose() {
    _durationTimer?.cancel();
    super.dispose();
  }

  void _onTutorialDismissed() {
    setState(() {
      _state = _state.copyWith(
        currentPhase: GuidedCheckInPhase.recording,
      );
    });
  }

  Future<void> _startRecording() async {
    try {
      final service = ref.read(voiceCaptureServiceProvider);
      final hasPermission = await service.hasPermission();

      if (!hasPermission) {
        if (mounted) {
          setState(() {
            _state = _state.copyWith(permissionDenied: true);
          });
        }
        return;
      }

      _currentAudioPath = await service.startRecording();

      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            isRecording: true,
            recordingDuration: Duration.zero,
            permissionDenied: false,
          );
        });
      }

      _durationTimer = Timer.periodic(const Duration(seconds: 1), (_) {
        if (mounted) {
          setState(() {
            _state = _state.copyWith(
              recordingDuration:
                  _state.recordingDuration + const Duration(seconds: 1),
            );
          });
        }
      });
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _state = _state.copyWith(error: 'Failed to start recording: $e');
        });
      }
    }
  }

  Future<void> _stopRecording() async {
    _durationTimer?.cancel();
    _durationTimer = null;

    try {
      final service = ref.read(voiceCaptureServiceProvider);
      final audioPath = await service.stopRecording();

      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            isRecording: false,
            currentPhase: GuidedCheckInPhase.processing,
          );
        });
      }

      await _processRecording(audioPath ?? _currentAudioPath ?? '');
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            isRecording: false,
            error: 'Failed to stop recording: $e',
          );
        });
      }
    }
  }

  Future<void> _processRecording(String audioPath) async {
    try {
      final processingService = ref.read(voiceProcessingServiceProvider);
      final result = await processingService.processVoice(
        audioPath: audioPath,
        processingType: 'edge',
        durationMs: _state.recordingDuration.inMilliseconds,
      );

      // Delete audio file after processing (NFR10: 60-second deletion)
      try {
        final file = File(audioPath);
        if (await file.exists()) {
          await file.delete();
        }
      } on Object {
        // Non-critical: file cleanup failure
      }

      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            currentPhase: GuidedCheckInPhase.results,
            checkInResult: result,
          );
        });
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _state = _state.copyWith(
            currentPhase: GuidedCheckInPhase.recording,
            error: 'Processing failed: $e',
          );
        });
      }
    }
  }

  Future<void> _handleTryAgain() async {
    setState(() {
      _state = _state.copyWith(
        currentPhase: GuidedCheckInPhase.recording,
        clearResult: true,
        clearError: true,
        recordingDuration: Duration.zero,
      );
    });
  }

  void _handleConfirmation(EmotionConfirmation confirmation) {
    final result = _state.checkInResult;
    if (result == null) return;
    setState(() {
      _state = _state.copyWith(
        checkInResult: result.applyConfirmation(
          emotion: confirmation.emotion,
          notes: confirmation.notes,
        ),
      );
    });
  }

  Future<void> _handleAcceptResult() async {
    final result = _state.checkInResult;
    if (result == null) return;

    try {
      final repository = ref.read(guidedCheckInRepositoryProvider);
      await repository.saveFirstCheckInResult(result);
      await repository.markOnboardingComplete();

      if (mounted) {
        widget.onComplete();
      }
    } on Object catch (e) {
      if (mounted) {
        setState(() {
          _state = _state.copyWith(error: 'Failed to save result: $e');
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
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
                  TextButton.icon(
                    onPressed: widget.onBack,
                    icon: const Icon(
                      Icons.arrow_back,
                      color: AppColors.textSecondary,
                    ),
                    label: const Text(
                      'Back',
                      style: TextStyle(color: AppColors.textSecondary),
                    ),
                    style: TextButton.styleFrom(
                      minimumSize: const Size(48, 48),
                    ),
                  ),
                ],
              ),
            ),

            // Main content
            Expanded(
              child: _buildPhaseContent(),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPhaseContent() {
    // Tutorial overlay is shown on top of recording UI
    if (_state.currentPhase == GuidedCheckInPhase.tutorial) {
      return Stack(
        children: [
          _buildRecordingContent(),
          TutorialOverlay(onDismiss: _onTutorialDismissed),
        ],
      );
    }

    return switch (_state.currentPhase) {
      GuidedCheckInPhase.recording => _buildRecordingContent(),
      GuidedCheckInPhase.processing => _buildProcessingContent(),
      GuidedCheckInPhase.results => _buildResultsContent(),
      _ => _buildRecordingContent(),
    };
  }

  Widget _buildRecordingContent() {
    return Center(
      child: VoiceCaptureWidget(
        isRecording: _state.isRecording,
        permissionDenied: _state.permissionDenied,
        recordingDuration: _state.recordingDuration,
        onStartRecording: _startRecording,
        onStopRecording: _stopRecording,
        onOpenSettings: () {
          // Platform-specific settings opening
        },
      ),
    );
  }

  Widget _buildProcessingContent() {
    return Center(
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
          const SizedBox(height: 24),
          const Text(
            'Analyzing your voice...',
            style: AppTypography.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(
            'This will only take a moment',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildResultsContent() {
    final result = _state.checkInResult;
    if (result == null) return const SizedBox.shrink();

    return SingleChildScrollView(
      padding: const EdgeInsets.all(24),
      child: Column(
        children: [
          const SizedBox(height: 16),
          ReadinessScoreDisplay(
            score: result.readinessScore,
            emotionDetected: result.emotionDetected,
            coachResponse: result.coachResponse,
            secondaryEmotions: result.secondaryEmotions,
            intensity: result.intensity,
            confidence: result.confidence,
            // Story 2.6: Guided check-in is always the first check-in → unknown baseline
            baselineDirection: BaselineDirection.unknown,
            baselineDisplayText:
                'Your first check-ins are building your baseline',
            // Story 2.7: Guided = first check-in, typically positive → standard tone
            toneThemeData: ToneThemeData.standard(),
          ),
          const SizedBox(height: 24),

          // Emotion confirmation card (Story 2.5)
          EmotionConfirmationCard(
            detectedEmotion: result.emotionDetected,
            secondaryEmotions: result.secondaryEmotions,
            onConfirmed: _handleConfirmation,
            onSkipped: () {},
          ),
          const SizedBox(height: 24),

          // Action buttons
          SizedBox(
            width: double.infinity,
            child: ElevatedButton(
              onPressed: _handleAcceptResult,
              style: ElevatedButton.styleFrom(
                backgroundColor: AppColors.primary,
                foregroundColor: AppColors.textPrimary,
                minimumSize: const Size(double.infinity, 56),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
              child: const Text(
                'Continue to App',
                style: TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
          const SizedBox(height: 12),
          TextButton(
            onPressed: _handleTryAgain,
            style: TextButton.styleFrom(
              minimumSize: const Size(double.infinity, 48),
            ),
            child: Text(
              'Try Again',
              style: AppTypography.buttonMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
