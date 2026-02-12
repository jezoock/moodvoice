import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Standard emotion labels used across the app
const List<String> standardEmotions = [
  'calm', 'content', 'focused', 'energized', 'mixed',
  'tired', 'anxious', 'stressed', 'sad', 'overwhelmed',
];

/// Emotion selector widget for confirmation/correction flow (Story 2.5, Task 3)
/// Displays detected emotion pre-selected with alternatives as tappable chips.
/// Per AC #2, #3: Alternatives based on detection confidence (secondary emotions first).
class EmotionSelectorWidget extends StatefulWidget {
  const EmotionSelectorWidget({
    required this.detectedEmotion,
    required this.onEmotionSelected,
    this.secondaryEmotions = const [],
    super.key,
  });

  final String detectedEmotion;
  final List<String> secondaryEmotions;
  final ValueChanged<String> onEmotionSelected;

  @override
  State<EmotionSelectorWidget> createState() => _EmotionSelectorWidgetState();
}

class _EmotionSelectorWidgetState extends State<EmotionSelectorWidget> {
  late String _selectedEmotion;

  @override
  void initState() {
    super.initState();
    _selectedEmotion = widget.detectedEmotion;
  }

  /// Build ordered emotion list: detected first, then secondary, then remaining
  List<String> get _orderedEmotions {
    final ordered = <String>[widget.detectedEmotion];

    // Add valid secondary emotions (must be in standard list, not duplicated)
    for (final emotion in widget.secondaryEmotions) {
      if (standardEmotions.contains(emotion) && !ordered.contains(emotion)) {
        ordered.add(emotion);
      }
    }

    // Add remaining standard emotions alphabetically
    final remaining = standardEmotions
        .where((e) => !ordered.contains(e))
        .toList()
      ..sort();
    ordered.addAll(remaining);

    return ordered;
  }

  void _onTap(String emotion) {
    setState(() {
      _selectedEmotion = emotion;
    });
    widget.onEmotionSelected(emotion);
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: 'Emotion selection. Currently detected: ${widget.detectedEmotion}',
      child: Wrap(
        spacing: 8,
        runSpacing: 8,
        children: _orderedEmotions.map((emotion) {
          final isSelected = emotion == _selectedEmotion;
          return _EmotionChip(
            emotion: emotion,
            isSelected: isSelected,
            onTap: () => _onTap(emotion),
          );
        }).toList(),
      ),
    );
  }
}

class _EmotionChip extends StatelessWidget {
  const _EmotionChip({
    required this.emotion,
    required this.isSelected,
    required this.onTap,
  });

  final String emotion;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: isSelected
          ? 'Selected: $emotion'
          : 'Select $emotion as your current emotion',
      button: true,
      selected: isSelected,
      child: GestureDetector(
        onTap: onTap,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
            decoration: BoxDecoration(
              color: isSelected
                  ? AppColors.primary.withOpacity( 0.2)
                  : AppColors.surface,
              borderRadius: BorderRadius.circular(24),
              border: Border.all(
                color: isSelected ? AppColors.primary : AppColors.border,
                width: isSelected ? 2 : 1,
              ),
              boxShadow: isSelected
                  ? [
                      BoxShadow(
                        color: AppColors.primary.withOpacity( 0.3),
                        blurRadius: 8,
                        offset: const Offset(0, 2),
                      ),
                    ]
                  : [
                      const BoxShadow(
                        color: AppColors.shadowDark,
                        blurRadius: 4,
                        offset: Offset(0, 2),
                      ),
                    ],
            ),
            child: Text(
              emotion,
              style: isSelected
                  ? AppTypography.labelLarge.copyWith(
                      color: AppColors.primary,
                    )
                  : AppTypography.labelLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
            ),
          ),
        ),
      ),
    );
  }
}
