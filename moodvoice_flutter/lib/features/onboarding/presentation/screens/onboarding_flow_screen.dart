import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/features/onboarding/domain/models/onboarding_step.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/processing_explanation_screen.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/voice_analysis_explanation_screen.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/welcome_screen.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/widgets/onboarding_progress_indicator.dart';
import 'package:moodvoice_flutter/features/onboarding/providers/onboarding_providers.dart';

/// Onboarding flow container screen (Story 1.3, Task 5.1)
/// AC #5: User can navigate back and forth between explanation screens
/// AC #7: After completion, user is taken to biometric consent flow
class OnboardingFlowScreen extends ConsumerStatefulWidget {
  final VoidCallback onComplete;

  const OnboardingFlowScreen({
    super.key,
    required this.onComplete,
  });

  @override
  ConsumerState<OnboardingFlowScreen> createState() =>
      _OnboardingFlowScreenState();
}

class _OnboardingFlowScreenState extends ConsumerState<OnboardingFlowScreen> {
  late PageController _pageController;

  @override
  void initState() {
    super.initState();
    _pageController = PageController();
  }

  @override
  void dispose() {
    _pageController.dispose();
    super.dispose();
  }

  void _goToPage(int index) {
    _pageController.animateToPage(
      index,
      duration: const Duration(milliseconds: 300),
      curve: Curves.easeInOut,
    );
  }

  void _onContinue() {
    final progress = ref.read(onboardingNotifierProvider);
    final notifier = ref.read(onboardingNotifierProvider.notifier);

    if (progress.isLastStep) {
      // Complete the final step and trigger onComplete
      notifier.completeStep(progress.currentStep);
      widget.onComplete();
    } else {
      // Complete current step and move to next
      notifier.completeStep(progress.currentStep);
      _goToPage(progress.currentStep.next!.index);
    }
  }

  void _onBack() {
    final notifier = ref.read(onboardingNotifierProvider.notifier);
    final progress = ref.read(onboardingNotifierProvider);

    if (progress.canGoBack) {
      notifier.goToPreviousStep();
      _goToPage(progress.currentStep.previous!.index);
    }
  }

  @override
  Widget build(BuildContext context) {
    final progress = ref.watch(onboardingNotifierProvider);

    // Mark step as viewed when screen is displayed
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!progress.hasViewedCurrentStep) {
        ref.read(onboardingNotifierProvider.notifier).markStepViewed();
      }
    });

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Column(
          children: [
            // Progress indicator
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 16),
              child: OnboardingProgressIndicator(
                currentStep: progress.currentStep,
                completedSteps: progress.completedSteps,
              ),
            ),

            // Page content
            Expanded(
              child: PageView(
                controller: _pageController,
                physics: const NeverScrollableScrollPhysics(),
                children: [
                  // Step 1: Welcome
                  WelcomeScreen(
                    onContinue: _onContinue,
                  ),
                  // Step 2: Voice Analysis Explanation
                  VoiceAnalysisExplanationScreen(
                    onBack: _onBack,
                    onContinue: _onContinue,
                  ),
                  // Step 3: Processing Explanation
                  ProcessingExplanationScreen(
                    onBack: _onBack,
                    onContinue: _onContinue,
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }
}
