import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Voice analysis explanation screen (Story 1.3, Task 3)
/// AC #2: Voice analysis technology described in plain language
/// AC #3: User understands speaking naturally is all that's required
/// AC #5: User can navigate back and forth between screens
/// AC #6: Screen reader compatibility (NFR31)
class VoiceAnalysisExplanationScreen extends ConsumerStatefulWidget {
  final VoidCallback onBack;
  final VoidCallback onContinue;

  const VoiceAnalysisExplanationScreen({
    super.key,
    required this.onBack,
    required this.onContinue,
  });

  @override
  ConsumerState<VoiceAnalysisExplanationScreen> createState() =>
      _VoiceAnalysisExplanationScreenState();
}

class _VoiceAnalysisExplanationScreenState
    extends ConsumerState<VoiceAnalysisExplanationScreen>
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
    ).animate(CurvedAnimation(
      parent: _animationController,
      curve: Curves.easeOut,
    ));
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // Honor reduced motion preference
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

                        // Title with semantic header
                        Semantics(
                          header: true,
                          child: Text(
                            'How It Works',
                            style: AppTypography.displaySmall.copyWith(
                              color: AppColors.textPrimary,
                            ),
                            textAlign: TextAlign.center,
                          ),
                        ),

                        const SizedBox(height: 32),

                        // Section 1: Your Voice Tells a Story
                        _SectionCard(
                          title: 'Your Voice Tells a Story',
                          content:
                              'Your voice naturally reveals how you\'re feeling - the tone, pace, and energy behind your words.',
                          secondaryContent:
                              'MoodVoice listens to HOW you speak, not just WHAT you say.',
                        ),

                        const SizedBox(height: 24),

                        // Section 2: Just Talk Naturally
                        _SectionCard(
                          title: 'Just Talk Naturally',
                          content: 'No structured questions. No mood logging.',
                          secondaryContent:
                              'Talk about your day, your mood, whatever\'s on your mind. 30-60 seconds is all you need.',
                        ),

                        const SizedBox(height: 24),

                        // Illustrative example
                        Container(
                          padding: const EdgeInsets.all(20),
                          decoration: BoxDecoration(
                            color: AppColors.surfaceElevated,
                            borderRadius: BorderRadius.circular(16),
                            border: Border.all(
                              color: AppColors.primary.withOpacity(0.3),
                              width: 1,
                            ),
                          ),
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Row(
                                children: [
                                  Icon(
                                    Icons.lightbulb_outline,
                                    color: AppColors.primary,
                                    size: 24,
                                    semanticLabel: 'Example',
                                  ),
                                  const SizedBox(width: 12),
                                  Text(
                                    'For example...',
                                    style: AppTypography.titleMedium.copyWith(
                                      color: AppColors.primary,
                                    ),
                                  ),
                                ],
                              ),
                              const SizedBox(height: 12),
                              Text(
                                'When you say "I\'m fine" but your voice sounds tired, MoodVoice notices.',
                                style: AppTypography.bodyMedium.copyWith(
                                  color: AppColors.textPrimary,
                                  fontStyle: FontStyle.italic,
                                ),
                              ),
                            ],
                          ),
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
                      // Back button (AC #5)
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
                      // Continue button
                      SizedBox(
                        height: 56,
                        child: ElevatedButton(
                          onPressed: widget.onContinue,
                          style: ElevatedButton.styleFrom(
                            backgroundColor: AppColors.primary,
                            foregroundColor: AppColors.textPrimary,
                            shape: RoundedRectangleBorder(
                              borderRadius: BorderRadius.circular(12),
                            ),
                            padding: const EdgeInsets.symmetric(horizontal: 32),
                            elevation: 0,
                          ),
                          child: Text(
                            'Continue',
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

/// Section card for content grouping
class _SectionCard extends StatelessWidget {
  final String title;
  final String content;
  final String? secondaryContent;

  const _SectionCard({
    required this.title,
    required this.content,
    this.secondaryContent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: AppColors.surfaceElevated,
        borderRadius: BorderRadius.circular(16),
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
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            title,
            style: AppTypography.titleLarge.copyWith(
              color: AppColors.textPrimary,
            ),
          ),
          const SizedBox(height: 12),
          Text(
            content,
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          if (secondaryContent != null) ...[
            const SizedBox(height: 8),
            Text(
              secondaryContent!,
              style: AppTypography.bodyMedium.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ],
        ],
      ),
    );
  }
}
