import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/widgets/crisis_hotlines_card.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/widgets/disclaimer_acknowledgment_checkbox.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/providers/wellness_disclaimers_providers.dart';

/// Main screen for displaying wellness disclaimers (Story 1.7, Task 3)
/// Per AC #1: Displays required disclaimers about MoodVoice not being a medical device
/// Per AC #2: Requires acknowledgment to proceed
/// Per AC #4: Crisis hotlines visible (1 tap away via expandable section)
class WellnessDisclaimersScreen extends ConsumerStatefulWidget {
  const WellnessDisclaimersScreen({
    required this.onBack,
    required this.onContinue,
    super.key,
  });

  /// Callback when user presses Back
  final VoidCallback onBack;

  /// Callback when user acknowledges and continues
  final VoidCallback onContinue;

  @override
  ConsumerState<WellnessDisclaimersScreen> createState() =>
      _WellnessDisclaimersScreenState();
}

class _WellnessDisclaimersScreenState
    extends ConsumerState<WellnessDisclaimersScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

  bool _isAcknowledged = false;
  bool _isSubmitting = false;

  @override
  void initState() {
    super.initState();
    _animationController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 400),
    );
    _fadeAnimation = Tween<double>(begin: 0, end: 1).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );
    _slideAnimation =
        Tween<Offset>(begin: const Offset(0, 0.1), end: Offset.zero).animate(
      CurvedAnimation(parent: _animationController, curve: Curves.easeOut),
    );

    // Check if we should skip animation (reduced motion)
    WidgetsBinding.instance.addPostFrameCallback((_) {
      final reduceMotion = MediaQuery.of(context).disableAnimations;
      if (reduceMotion) {
        _animationController.value = 1.0;
      } else {
        _animationController.forward();
      }
    });
  }

  @override
  void dispose() {
    _animationController.dispose();
    super.dispose();
  }

  Future<void> _handleContinue() async {
    if (!_isAcknowledged || _isSubmitting) return;

    setState(() => _isSubmitting = true);

    try {
      // Save acknowledgment
      await ref.read(acknowledgeDisclaimersProvider.future);

      if (mounted) {
        widget.onContinue();
      }
    } finally {
      if (mounted) {
        setState(() => _isSubmitting = false);
      }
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
                // Back button row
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

                // Scrollable content
                Expanded(
                  child: SingleChildScrollView(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        // Title with semantic header
                        Semantics(
                          header: true,
                          child: Text(
                            'Important Information',
                            style: Theme.of(context)
                                .textTheme
                                .headlineSmall
                                ?.copyWith(
                                  color: AppColors.textPrimary,
                                  fontWeight: FontWeight.bold,
                                ),
                          ),
                        ),
                        const SizedBox(height: 24),

                        // Disclaimers card
                        _buildDisclaimersCard(context),
                        const SizedBox(height: 16),

                        // Crisis resources card
                        const CrisisHotlinesCard(),
                        const SizedBox(height: 24),

                        // Acknowledgment checkbox
                        DisclaimerAcknowledgmentCheckbox(
                          isChecked: _isAcknowledged,
                          onChanged: (value) {
                            setState(() => _isAcknowledged = value);
                          },
                        ),
                        const SizedBox(height: 24),

                        // Continue button
                        SizedBox(
                          width: double.infinity,
                          height: 56,
                          child: ElevatedButton(
                            onPressed: _isAcknowledged && !_isSubmitting
                                ? _handleContinue
                                : null,
                            style: ElevatedButton.styleFrom(
                              backgroundColor: AppColors.primary,
                              foregroundColor: AppColors.textPrimary,
                              disabledBackgroundColor: AppColors.disabled,
                              disabledForegroundColor: AppColors.textDisabled,
                              shape: RoundedRectangleBorder(
                                borderRadius: BorderRadius.circular(12),
                              ),
                            ),
                            child: _isSubmitting
                                ? const SizedBox(
                                    width: 24,
                                    height: 24,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2,
                                      color: AppColors.textPrimary,
                                    ),
                                  )
                                : const Text(
                                    'Continue',
                                    style: TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                          ),
                        ),
                        const SizedBox(height: 16),
                      ],
                    ),
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildDisclaimersCard(BuildContext context) {
    return Card(
      color: AppColors.surface,
      elevation: 0,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
        side: const BorderSide(color: AppColors.border),
      ),
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Please Read Carefully',
              style: Theme.of(context).textTheme.titleMedium?.copyWith(
                    color: AppColors.textPrimary,
                    fontWeight: FontWeight.w600,
                  ),
            ),
            const SizedBox(height: 16),

            // Disclaimer 1
            _buildDisclaimerItem(
              context,
              icon: Icons.info_outline,
              text: 'MoodVoice is a wellness tool, not a medical device',
            ),

            // Disclaimer 2
            _buildDisclaimerItem(
              context,
              icon: Icons.medical_services_outlined,
              text:
                  'This is not a substitute for professional mental health care',
            ),

            // Disclaimer 3
            _buildDisclaimerItem(
              context,
              icon: Icons.emergency_outlined,
              text:
                  "If you're in crisis, please contact emergency services or a crisis hotline",
            ),

            // Disclaimer 4
            _buildDisclaimerItem(
              context,
              icon: Icons.psychology_outlined,
              text:
                  'Emotion detection is for self-awareness, not clinical diagnosis',
              isLast: true,
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildDisclaimerItem(
    BuildContext context, {
    required IconData icon,
    required String text,
    bool isLast = false,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: isLast ? 0 : 12),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(
            icon,
            color: AppColors.primary,
            size: 20,
          ),
          const SizedBox(width: 12),
          Expanded(
            child: Text(
              text,
              style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                    color: AppColors.textPrimary,
                    height: 1.4,
                  ),
            ),
          ),
        ],
      ),
    );
  }
}
