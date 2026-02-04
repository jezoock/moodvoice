import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/presentation/widgets/processing_option_card.dart';

/// Biometric consent screen (Story 1.4, Task 2)
/// Per AC #1: Consent options presented clearly with plain language
/// Per AC #2, #3: Edge and cloud processing options
/// Per AC #4: Consent captured BEFORE any voice recording (BIPA compliance)
/// Per AC #6: User cannot proceed without explicit choice
/// Per AC #8: Screen reader compatibility
class BiometricConsentScreen extends ConsumerStatefulWidget {
  const BiometricConsentScreen({
    required this.onBack,
    required this.onConsentGranted,
    super.key,
  });

  final VoidCallback onBack;
  final void Function(ProcessingPreference preference) onConsentGranted;

  @override
  ConsumerState<BiometricConsentScreen> createState() =>
      _BiometricConsentScreenState();
}

class _BiometricConsentScreenState extends ConsumerState<BiometricConsentScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  ProcessingPreference? _selectedPreference;
  bool _isCheckboxChecked = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 600),
    );

    _fadeAnimation = CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    );

    _slideAnimation = Tween<Offset>(
      begin: const Offset(0, 0.1),
      end: Offset.zero,
    ).animate(
      CurvedAnimation(
        parent: _animationController,
        curve: Curves.easeOut,
      ),
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Honor reduced motion preference (AC #8, Task 7)
    final reduceMotion = MediaQuery.of(context).disableAnimations;
    if (reduceMotion) {
      _animationController.value = 1.0;
    } else {
      _animationController.forward();
    }
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  /// Check if user can proceed (AC #6)
  bool get _canProceed => _selectedPreference != null && _isCheckboxChecked;

  void _onSelectPreference(ProcessingPreference preference) {
    setState(() {
      _selectedPreference = preference;
    });
  }

  void _onToggleCheckbox(bool? value) {
    setState(() {
      _isCheckboxChecked = value ?? false;
    });
  }

  void _onAgree() {
    if (_canProceed && _selectedPreference != null) {
      widget.onConsentGranted(_selectedPreference!);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: FadeTransition(
          opacity: _fadeAnimation,
          child: SlideTransition(
            position: _slideAnimation,
            child: Column(
              children: [
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.symmetric(horizontal: 24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        const SizedBox(height: 32),

                        // Title with semantic header (AC #8)
                        Semantics(
                          header: true,
                          child: Text(
                            'Your Consent, Your Control',
                            style: AppTypography.displaySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        const SizedBox(height: 16),

                        // Intro text (AC #1 - plain language)
                        Text(
                          "Before MoodVoice can analyze your voice, we need your explicit consent. Choose how you'd like your voice to be processed:",
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 32),

                        // Processing option cards (AC #2, #3)
                        Row(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            // Edge option (AC #2)
                            Expanded(
                              child: ProcessingOptionCard(
                                preference: ProcessingPreference.edge,
                                isSelected: _selectedPreference == ProcessingPreference.edge,
                                onTap: () => _onSelectPreference(ProcessingPreference.edge),
                              ),
                            ),
                            const SizedBox(width: 16),
                            // Cloud option (AC #3)
                            Expanded(
                              child: ProcessingOptionCard(
                                preference: ProcessingPreference.cloud,
                                isSelected: _selectedPreference == ProcessingPreference.cloud,
                                onTap: () => _onSelectPreference(ProcessingPreference.cloud),
                              ),
                            ),
                          ],
                        ),

                        const SizedBox(height: 24),

                        // Consent checkbox (AC #6 - explicit choice required)
                        _ConsentCheckbox(
                          value: _isCheckboxChecked,
                          onChanged: _onToggleCheckbox,
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),

                // Navigation buttons
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Row(
                    children: [
                      // Back button
                      SizedBox(
                        height: 56,
                        child: TextButton(
                          onPressed: widget.onBack,
                          style: TextButton.styleFrom(
                            foregroundColor: AppColors.textSecondary,
                            padding: const EdgeInsets.symmetric(horizontal: 24),
                            minimumSize: const Size(48, 48),
                          ),
                          child: Text(
                            'Back',
                            style: AppTypography.buttonLarge.copyWith(
                              color: AppColors.textSecondary,
                            ),
                          ),
                        ),
                      ),
                      const Spacer(),
                      // I Agree button (AC #6 - disabled until conditions met)
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: _canProceed ? _onAgree : null,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                            disabledBackgroundColor: AppColors.disabled,
                            disabledForegroundColor: AppColors.textDisabled,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            elevation: 0,
                          ),
                          child: const Text(
                            'I Agree',
                            style: AppTypography.buttonLarge,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

/// Consent checkbox with label (AC #6)
class _ConsentCheckbox extends StatelessWidget {
  const _ConsentCheckbox({
    required this.value,
    required this.onChanged,
  });

  final bool value;
  final void Function(bool?) onChanged;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: 24,
            height: 24,
            child: Checkbox(
              value: value,
              onChanged: onChanged,
              activeColor: AppColors.primary,
              checkColor: AppColors.textPrimary,
              side: BorderSide(
                color: value ? AppColors.primary : AppColors.textSecondary,
              ),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: GestureDetector(
              onTap: () => onChanged(!value),
              child: Text(
                'I understand and consent to voice data processing as described above.',
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.textSecondary,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
