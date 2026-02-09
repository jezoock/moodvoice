import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Voice capture widget with mic button and recording states (Story 1.8, Task 5)
/// Per AC #2: Speak naturally with real-time feedback that voice is being captured
/// Per AC #3: Microphone permission requested at check-in time
class VoiceCaptureWidget extends StatelessWidget {
  const VoiceCaptureWidget({
    required this.isRecording,
    required this.onStartRecording,
    required this.onStopRecording,
    required this.onOpenSettings,
    super.key,
    this.permissionDenied = false,
    this.recordingDuration = Duration.zero,
    this.amplitude = 0.0,
  });

  final bool isRecording;
  final bool permissionDenied;
  final Duration recordingDuration;
  final double amplitude;
  final VoidCallback onStartRecording;
  final VoidCallback onStopRecording;
  final VoidCallback onOpenSettings;

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    if (permissionDenied) {
      return _buildPermissionDenied();
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Status text
        Text(
          isRecording ? "I'm listening..." : 'Ready when you are',
          style: AppTypography.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 32),

        // Mic button
        Semantics(
          label: isRecording ? 'Stop recording' : 'Start recording',
          button: true,
          child: GestureDetector(
            key: const Key('mic_button'),
            onTap: isRecording ? onStopRecording : onStartRecording,
            child: Container(
              width: 72,
              height: 72,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isRecording ? AppColors.error : AppColors.primary,
                boxShadow: isRecording
                    ? [
                        BoxShadow(
                          color: AppColors.primary.withAlpha(
                            76 + (amplitude * 128).clamp(0, 128).toInt(),
                          ),
                          blurRadius: 16 + (amplitude * 16),
                          spreadRadius: 4 + (amplitude * 8),
                        ),
                      ]
                    : [
                        const BoxShadow(
                          color: AppColors.shadowDark,
                          blurRadius: 8,
                          offset: Offset(0, 4),
                        ),
                      ],
              ),
              child: Icon(
                isRecording ? Icons.stop : Icons.mic,
                color: AppColors.textPrimary,
                size: 32,
              ),
            ),
          ),
        ),
        const SizedBox(height: 16),

        // Duration or instruction text
        if (isRecording) ...[
          Text(
            _formatDuration(recordingDuration),
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Tap to finish',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ] else
          Text(
            'Tap to begin',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
      ],
    );
  }

  Widget _buildPermissionDenied() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        const Icon(
          Icons.mic_off,
          color: AppColors.textSecondary,
          size: 48,
        ),
        const SizedBox(height: 16),
        const Text(
          'Microphone access is needed',
          style: AppTypography.titleMedium,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 8),
        Text(
          "MoodVoice needs microphone access to analyze your voice and understand how you're feeling.",
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: 24),
        ElevatedButton(
          onPressed: onOpenSettings,
          style: ElevatedButton.styleFrom(
            backgroundColor: AppColors.primary,
            foregroundColor: AppColors.textPrimary,
            minimumSize: const Size(200, 48),
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
            ),
          ),
          child: const Text(
            'Open Settings',
            style: AppTypography.buttonLarge,
          ),
        ),
      ],
    );
  }
}
