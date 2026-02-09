import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';

/// Styled checkbox for disclaimer acknowledgment (Story 1.7, Task 5)
/// Per AC #2: User must acknowledge disclaimers to proceed
/// Per Task 5.1: Accessible with proper semantics for screen readers
class DisclaimerAcknowledgmentCheckbox extends StatelessWidget {
  const DisclaimerAcknowledgmentCheckbox({
    required this.isChecked,
    required this.onChanged,
    super.key,
  });

  /// Whether the checkbox is currently checked
  final bool isChecked;

  /// Callback when the checkbox value changes
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => onChanged(!isChecked),
      borderRadius: BorderRadius.circular(8),
      child: Semantics(
        label: 'I have read and understand these disclaimers. '
            '${isChecked ? "Checked" : "Unchecked"}',
        toggled: isChecked,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8),
          child: Row(
            children: [
              // Checkbox with minimum touch target
              SizedBox(
                width: 48,
                height: 48,
                child: Center(
                  child: Checkbox(
                    value: isChecked,
                    onChanged: (value) => onChanged(value ?? false),
                    activeColor: AppColors.primary,
                    checkColor: AppColors.textPrimary,
                    side: BorderSide(
                      color: isChecked
                          ? AppColors.primary
                          : AppColors.textSecondary,
                      width: 2,
                    ),
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 8),

              // Label text
              Expanded(
                child: Text(
                  'I have read and understand these disclaimers',
                  style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                        color: AppColors.textPrimary,
                      ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
