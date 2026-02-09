import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Visual amplitude indicator with recording duration and silence detection
/// (Story 2.1, Task 5)
/// Per AC #2: Visual feedback shows the app is listening
/// Per AC #3: Silence detected → offer to stop recording
/// Per AC #5: Duration displayed in MM:SS format
class VoiceWaveform extends StatelessWidget {
  const VoiceWaveform({
    required this.amplitude,
    required this.recordingDuration,
    this.silenceDetected = false,
    super.key,
  });

  final double amplitude;
  final Duration recordingDuration;
  final bool silenceDetected;

  String _formatDuration(Duration duration) {
    final minutes = duration.inMinutes;
    final seconds = duration.inSeconds % 60;
    return '$minutes:${seconds.toString().padLeft(2, '0')}';
  }

  @override
  Widget build(BuildContext context) {
    final disableAnimations = MediaQuery.of(context).disableAnimations;

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Status text
        const Text(
          "I'm listening...",
          style: AppTypography.titleLarge,
          textAlign: TextAlign.center,
        ),
        const SizedBox(height: AppTheme.spacingLarge),

        // Pulsing amplitude circle
        _AmplitudeCircle(
          amplitude: amplitude,
          disableAnimations: disableAnimations,
        ),
        const SizedBox(height: AppTheme.spacingLarge),

        // Duration display
        Text(
          _formatDuration(recordingDuration),
          style: AppTypography.headlineMedium.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        const SizedBox(height: AppTheme.spacingSmall),

        // Silence detection message
        if (silenceDetected)
          Text(
            'Silence detected \u2014 tap to finish',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.primaryLight,
            ),
          ),
      ],
    );
  }
}

/// Pulsing circle that responds to amplitude (0.0-1.0)
/// Calm, not frantic - neuromorphic design
class _AmplitudeCircle extends StatelessWidget {
  const _AmplitudeCircle({
    required this.amplitude,
    required this.disableAnimations,
  });

  final double amplitude;
  final bool disableAnimations;

  @override
  Widget build(BuildContext context) {
    // Base size + amplitude-driven expansion
    const baseSize = 100.0;
    final expansion = disableAnimations ? 0.0 : amplitude * 30;
    final size = baseSize + expansion;
    final glowAlpha = (40 + (amplitude * 100)).clamp(0, 140).toInt();

    return SizedBox(
      width: 160,
      height: 160,
      child: Center(
        child: Container(
          width: size,
          height: size,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.primary.withAlpha(50),
            boxShadow: [
              BoxShadow(
                color: AppColors.primary.withAlpha(glowAlpha),
                blurRadius: 24 + (amplitude * 24),
                spreadRadius: 4 + (amplitude * 12),
              ),
            ],
          ),
          child: Center(
            child: Container(
              width: 60,
              height: 60,
              decoration: const BoxDecoration(
                shape: BoxShape.circle,
                color: AppColors.primary,
              ),
              child: const Icon(
                Icons.mic,
                color: AppColors.textPrimary,
                size: 28,
              ),
            ),
          ),
        ),
      ),
    );
  }
}
