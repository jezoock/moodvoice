import 'package:flutter/material.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Research contribution consent screen (Story 1.5, Task 2)
/// Per FR35: Optional anonymized data contribution
/// Per AC #1: Purpose of research contribution clearly explained
/// Per AC #2: Full anonymization process described
/// Per AC #3: User can opt-in to research contribution
/// Per AC #4: User can skip/decline without pressure or guilt
/// Per AC #7: Screen reader compatibility
class ResearchConsentScreen extends StatefulWidget {
  const ResearchConsentScreen({
    required this.onBack,
    required this.onChoiceMade,
    super.key,
  });

  final VoidCallback onBack;
  final void Function({required bool isOptedIn}) onChoiceMade;

  @override
  State<ResearchConsentScreen> createState() => _ResearchConsentScreenState();
}

class _ResearchConsentScreenState extends State<ResearchConsentScreen>
    with SingleTickerProviderStateMixin {
  late AnimationController _animationController;
  late Animation<double> _fadeAnimation;
  late Animation<Offset> _slideAnimation;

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
    // Honor reduced motion preference (AC #7, Task 5)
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

  void _onOptIn() {
    widget.onChoiceMade(isOptedIn: true);
  }

  void _onOptOut() {
    widget.onChoiceMade(isOptedIn: false);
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

                        // Title with semantic header (AC #7)
                        Semantics(
                          header: true,
                          child: Text(
                            'Help Improve Emotion Detection',
                            style: AppTypography.displaySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        const SizedBox(height: 24),

                        // Intro text - privacy first
                        Text(
                          'Your voice stays private - we never share recordings.',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textPrimary,
                            fontWeight: FontWeight.w500,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 16),

                        // Explanation text
                        Text(
                          'But you can help improve emotion detection for everyone by sharing anonymized patterns:',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 24),

                        // What we use / don't use card (AC #2)
                        _buildExplanationCard(),

                        const SizedBox(height: 24),

                        // No pressure message (AC #4)
                        Text(
                          'This is completely optional. Either choice is fine.',
                          style: AppTypography.bodyMedium.copyWith(
                            color: AppColors.textSecondary,
                          ),
                          textAlign: TextAlign.center,
                        ),

                        const SizedBox(height: 32),
                      ],
                    ),
                  ),
                ),

                // Button section
                Padding(
                  padding: const EdgeInsets.all(24),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      // Choice buttons - equally styled (AC #4 - no dark patterns)
                      Row(
                        children: [
                          // Yes button (AC #3)
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: ElevatedButton(
                                onPressed: _onOptIn,
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: AppColors.primary,
                                  foregroundColor: AppColors.textPrimary,
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                  elevation: 0,
                                ),
                                child: Text(
                                  "Yes, I'll Contribute",
                                  style: AppTypography.buttonLarge.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                          const SizedBox(width: 16),
                          // No button - equally styled, NOT diminished (AC #4)
                          Expanded(
                            child: SizedBox(
                              height: 56,
                              child: OutlinedButton(
                                onPressed: _onOptOut,
                                style: OutlinedButton.styleFrom(
                                  foregroundColor: AppColors.textPrimary,
                                  side: const BorderSide(
                                    color: AppColors.textSecondary,
                                    width: 1.5,
                                  ),
                                  shape: RoundedRectangleBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                                child: Text(
                                  'No Thanks',
                                  style: AppTypography.buttonLarge.copyWith(
                                    color: AppColors.textPrimary,
                                  ),
                                  textAlign: TextAlign.center,
                                ),
                              ),
                            ),
                          ),
                        ],
                      ),

                      const SizedBox(height: 16),

                      // Settings reminder
                      Text(
                        'You can change your mind anytime in Settings.',
                        style: AppTypography.bodySmall.copyWith(
                          color: AppColors.textTertiary,
                        ),
                        textAlign: TextAlign.center,
                      ),

                      const SizedBox(height: 8),

                      // Back button
                      TextButton(
                        onPressed: widget.onBack,
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.textSecondary,
                          minimumSize: const Size(48, 48),
                        ),
                        child: Text(
                          'Back',
                          style: AppTypography.buttonLarge.copyWith(
                            color: AppColors.textSecondary,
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

  /// Build the explanation card showing what data is/isn't used (AC #2)
  Widget _buildExplanationCard() {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // What we'd use section
          Text(
            "What we'd use:",
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 8),
          _buildBulletPoint('Emotion detection accuracy data'),
          _buildBulletPoint(
            'Usage patterns (how often you check in, not what you say)',
          ),

          const SizedBox(height: 20),

          // What we NEVER use section (NFR15 - No PII)
          Text(
            'What we NEVER use:',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.error,
            ),
          ),
          const SizedBox(height: 8),
          _buildBulletPoint('Your voice recordings', isNever: true),
          _buildBulletPoint('Your identity', isNever: true),
          _buildBulletPoint('Your personal details', isNever: true),
        ],
      ),
    );
  }

  /// Build a bullet point item
  Widget _buildBulletPoint(String text, {bool isNever = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 4),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            isNever ? '\u2717 ' : '\u2022 ', // ✗ or •
            style: AppTypography.bodyMedium.copyWith(
              color: isNever ? AppColors.error : AppColors.primary,
            ),
          ),
          Expanded(
            child: Text(
              text,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
        ],
      ),
    );
  }
}
