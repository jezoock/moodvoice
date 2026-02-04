import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';

/// Selectable processing option card for consent screen (Story 1.4)
/// Per AC #2, #3: Display edge and cloud processing options
/// Per AC #6: Visual selection state for explicit choice
class ProcessingOptionCard extends StatelessWidget {
  const ProcessingOptionCard({
    required this.preference,
    required this.isSelected,
    required this.onTap,
    super.key,
  });

  final ProcessingPreference preference;
  final bool isSelected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      selected: isSelected,
      button: true,
      label: '${preference.displayName}, ${isSelected ? "selected" : "not selected"}',
      child: GestureDetector(
        onTap: onTap,
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 200),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: AppColors.surfaceElevated,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(
              color: isSelected ? AppColors.primary : Colors.transparent,
              width: 2,
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.2),
                offset: const Offset(4, 4),
                blurRadius: 8,
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.03),
                offset: const Offset(-4, -4),
                blurRadius: 8,
              ),
              if (isSelected)
                BoxShadow(
                  color: AppColors.primary.withOpacity(0.2),
                  blurRadius: 12,
                  spreadRadius: 2,
                ),
            ],
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              // Icon and title
              Row(
                children: [
                  Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? AppColors.primary.withOpacity(0.2)
                          : AppColors.primary.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: Icon(
                      preference == ProcessingPreference.edge
                          ? Icons.phone_android
                          : Icons.cloud_outlined,
                      color: isSelected ? AppColors.primary : AppColors.textSecondary,
                      size: 24,
                      semanticLabel: '',
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 12),
              Text(
                preference.displayName.replaceAll(' Processing', ''),
                style: AppTypography.titleMedium.copyWith(
                  color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                ),
              ),
              const SizedBox(height: 12),
              // Features list
              ...preference.benefits.map(
                (benefit) => Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 6,
                        height: 6,
                        margin: const EdgeInsets.only(top: 6),
                        decoration: BoxDecoration(
                          color: isSelected ? AppColors.primary : AppColors.textSecondary,
                          shape: BoxShape.circle,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          benefit,
                          style: AppTypography.bodySmall.copyWith(
                            color: isSelected ? AppColors.textPrimary : AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 8),
              // Trust signal
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                decoration: BoxDecoration(
                  color: isSelected
                      ? AppColors.primary.withOpacity(0.2)
                      : AppColors.primary.withOpacity(0.1),
                  borderRadius: BorderRadius.circular(6),
                ),
                child: Text(
                  preference.trustSignal,
                  style: AppTypography.labelSmall.copyWith(
                    color: isSelected ? AppColors.primary : AppColors.textTertiary,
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
