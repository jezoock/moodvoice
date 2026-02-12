import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/emotion_confirmation.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/widgets/emotion_selector_widget.dart';

/// Confirmation card for emotion detection results (Story 2.5, Task 4)
/// Per AC #1: User can confirm emotion with single tap
/// Per AC #2: User can correct by selecting from alternatives
/// Per AC #4: User can add a brief text note (optional, max 200 chars)
/// Per AC #6: User can skip confirmation entirely
/// Per AC #7: Non-intrusive, collapsible, doesn't block results
class EmotionConfirmationCard extends StatefulWidget {
  const EmotionConfirmationCard({
    required this.detectedEmotion,
    required this.onConfirmed,
    required this.onSkipped,
    this.secondaryEmotions = const [],
    super.key,
  });

  final String detectedEmotion;
  final List<String> secondaryEmotions;
  final ValueChanged<EmotionConfirmation> onConfirmed;
  final VoidCallback onSkipped;

  @override
  State<EmotionConfirmationCard> createState() =>
      _EmotionConfirmationCardState();
}

enum _CardState { collapsed, correcting }

class _EmotionConfirmationCardState extends State<EmotionConfirmationCard> {
  _CardState _state = _CardState.collapsed;
  late String _selectedEmotion;
  final _notesController = TextEditingController();

  @override
  void initState() {
    super.initState();
    _selectedEmotion = widget.detectedEmotion;
  }

  @override
  void dispose() {
    _notesController.dispose();
    super.dispose();
  }

  void _onYes() {
    widget.onConfirmed(EmotionConfirmation(
      emotion: widget.detectedEmotion,
      wasCorrected: false,
    ));
  }

  void _onNotQuite() {
    setState(() {
      _state = _CardState.correcting;
    });
  }

  void _onConfirmCorrection() {
    final notes = _notesController.text.trim();
    widget.onConfirmed(EmotionConfirmation(
      emotion: _selectedEmotion,
      wasCorrected: _selectedEmotion != widget.detectedEmotion,
      notes: notes.isNotEmpty ? notes : null,
    ));
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Emotion confirmation. Detected: ${widget.detectedEmotion}',
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.backgroundCard,
          borderRadius: BorderRadius.circular(16),
          boxShadow: const [
            BoxShadow(
              color: AppColors.shadowDark,
              blurRadius: 8,
              offset: Offset(0, 4),
            ),
          ],
        ),
        child: _state == _CardState.collapsed
            ? _buildCollapsed()
            : _buildCorrecting(),
      ),
    );
  }

  Widget _buildCollapsed() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Text(
          'Does this feel right?',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: 16),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                label: "Yes, that's right",
                onTap: _onYes,
                isPrimary: true,
              ),
            ),
            const SizedBox(width: 8),
            Expanded(
              child: _ActionButton(
                label: 'Not quite',
                onTap: _onNotQuite,
                isPrimary: false,
              ),
            ),
          ],
        ),
        const SizedBox(height: 8),
        GestureDetector(
          onTap: widget.onSkipped,
          child: Padding(
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: Text(
              'Skip',
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textTertiary,
              ),
            ),
          ),
        ),
      ],
    );
  }

  Widget _buildCorrecting() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Text(
          'What feels more accurate?',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: 16),
        EmotionSelectorWidget(
          detectedEmotion: widget.detectedEmotion,
          secondaryEmotions: widget.secondaryEmotions,
          onEmotionSelected: (emotion) {
            setState(() {
              _selectedEmotion = emotion;
            });
          },
        ),
        const SizedBox(height: 16),
        Semantics(
          label: 'Optional note about how you\'re feeling',
          child: TextField(
            controller: _notesController,
            maxLength: 200,
            decoration: InputDecoration(
              hintText: 'Add a note (optional)',
              hintStyle: AppTypography.bodyMedium.copyWith(
                color: AppColors.textTertiary,
              ),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.border),
              ),
              focusedBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(12),
                borderSide: const BorderSide(color: AppColors.primary),
              ),
              filled: true,
              fillColor: AppColors.surface,
            ),
            style: AppTypography.bodyMedium,
          ),
        ),
        const SizedBox(height: 16),
        _ActionButton(
          label: 'Confirm',
          onTap: _onConfirmCorrection,
          isPrimary: true,
        ),
      ],
    );
  }
}

class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.label,
    required this.onTap,
    required this.isPrimary,
  });

  final String label;
  final VoidCallback onTap;
  final bool isPrimary;

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        padding: const EdgeInsets.symmetric(vertical: 12, horizontal: 16),
        decoration: BoxDecoration(
          color: isPrimary ? AppColors.primary : AppColors.surface,
          borderRadius: BorderRadius.circular(12),
          border: isPrimary
              ? null
              : Border.all(color: AppColors.border),
        ),
        alignment: Alignment.center,
        child: Text(
          label,
          style: AppTypography.buttonMedium.copyWith(
            color: isPrimary ? AppColors.textPrimary : AppColors.textSecondary,
          ),
          textAlign: TextAlign.center,
        ),
      ),
    );
  }
}
