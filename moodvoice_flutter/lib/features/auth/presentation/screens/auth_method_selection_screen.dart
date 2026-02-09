import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';

/// Screen for selecting authentication method (biometric or PIN)
/// AC #1: User can configure biometric authentication
/// AC #2: User can alternatively set up a 6-digit PIN
/// AC #5: Auth flow meets WCAG 2.1 AA standards
/// AC #6: All touch targets are minimum 48x48dp
class AuthMethodSelectionScreen extends ConsumerWidget {
  const AuthMethodSelectionScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(flex: 2),

              // Title
              Semantics(
                header: true,
                child: Text(
                  'Protect Your\nEmotional Data',
                  style: AppTypography.displayMedium.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 16),

              // Subtitle
              Text(
                'Choose how you want to secure your MoodVoice data',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),

              const Spacer(flex: 2),

              // Biometric option
              _AuthMethodCard(
                icon: Icons.fingerprint,
                title: 'Use Biometrics',
                description: 'Face ID, Touch ID, or fingerprint',
                semanticLabel:
                    'Use biometric authentication like Face ID, Touch ID, or fingerprint',
                onTap: () => context.go('/auth/setup/biometric'),
              ),

              const SizedBox(height: 16),

              // PIN option
              _AuthMethodCard(
                icon: Icons.dialpad,
                title: 'Use PIN',
                description: 'Set up a 6-digit PIN',
                semanticLabel: 'Use a 6-digit PIN for authentication',
                onTap: () => context.go('/auth/setup/pin'),
              ),

              const Spacer(flex: 3),

              // Privacy note
              Semantics(
                label: 'Privacy note',
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.lock_outline,
                        color: AppColors.primary,
                        size: 24,
                        semanticLabel: '',
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your data never leaves your device. All processing happens locally.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}

/// Neuromorphic card for auth method selection
class _AuthMethodCard extends StatelessWidget {
  const _AuthMethodCard({
    required this.icon,
    required this.title,
    required this.description,
    required this.semanticLabel,
    required this.onTap,
  });
  final IconData icon;
  final String title;
  final String description;
  final String semanticLabel;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Semantics(
      button: true,
      label: semanticLabel,
      child: Material(
        color: Colors.transparent,
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(16),
          child: Container(
            // AC #6: Minimum 48x48dp touch target (this card is larger)
            constraints: const BoxConstraints(minHeight: 80),
            padding: const EdgeInsets.all(20),
            decoration: BoxDecoration(
              color: AppColors.surfaceElevated,
              borderRadius: BorderRadius.circular(16),
              // Neuromorphic shadows
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withOpacity(0.3),
                  offset: const Offset(6, 6),
                  blurRadius: 12,
                ),
                BoxShadow(
                  color: Colors.white.withOpacity(0.05),
                  offset: const Offset(-6, -6),
                  blurRadius: 12,
                ),
              ],
            ),
            child: Row(
              children: [
                Container(
                  width: 56,
                  height: 56,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Icon(
                    icon,
                    color: AppColors.primary,
                    size: 28,
                    semanticLabel: '',
                  ),
                ),
                const SizedBox(width: 16),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: AppTypography.titleMedium.copyWith(
                          color: AppColors.textPrimary,
                        ),
                      ),
                      const SizedBox(height: 4),
                      Text(
                        description,
                        style: AppTypography.bodyMedium.copyWith(
                          color: AppColors.textSecondary,
                        ),
                      ),
                    ],
                  ),
                ),
                const Icon(
                  Icons.chevron_right,
                  color: AppColors.textSecondary,
                  size: 24,
                  semanticLabel: '',
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
