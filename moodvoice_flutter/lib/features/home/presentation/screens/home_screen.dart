import 'package:flutter/material.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/routing/app_router.dart';

/// MoodVoice home screen - main dashboard
/// Per UX spec: Neuromorphic design with dark theme
class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: CustomScrollView(
          slivers: [
            // App Bar
            SliverAppBar(
              backgroundColor: AppColors.background,
              floating: true,
              title: const Text(
                'MoodVoice',
                style: AppTypography.headlineMedium,
              ),
              actions: [
                // Crisis button - always visible (1 tap away per FR22)
                IconButton(
                  onPressed: () => context.push(AppRoutes.crisis),
                  icon: const Icon(Icons.emergency),
                  tooltip: 'Crisis Resources',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(
                      AppTheme.minTouchTarget,
                      AppTheme.minTouchTarget,
                    ),
                  ),
                ),
                // Settings
                IconButton(
                  onPressed: () => context.push(AppRoutes.settings),
                  icon: const Icon(Icons.settings_outlined),
                  tooltip: 'Settings',
                  style: IconButton.styleFrom(
                    minimumSize: const Size(
                      AppTheme.minTouchTarget,
                      AppTheme.minTouchTarget,
                    ),
                  ),
                ),
              ],
            ),

            // Main content
            SliverPadding(
              padding: const EdgeInsets.all(AppTheme.spacingMedium),
              sliver: SliverList(
                delegate: SliverChildListDelegate([
                  // Readiness Score Card (placeholder)
                  _ReadinessScoreCard(),

                  const SizedBox(height: AppTheme.spacingLarge),

                  // Quick Actions
                  _QuickActionsSection(),

                  const SizedBox(height: AppTheme.spacingLarge),

                  // Recent Check-ins (placeholder)
                  _RecentCheckInsCard(),
                ]),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Readiness score display card
class _ReadinessScoreCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingLarge),
      decoration: AppTheme.neuromorphicDecoration(),
      child: Column(
        children: [
          Text(
            'Your Readiness Score',
            style: AppTypography.titleMedium.copyWith(
              color: AppColors.textSecondary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          // Placeholder score
          Text(
            '--',
            style: AppTypography.readinessScore.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
          const SizedBox(height: AppTheme.spacingSmall),
          Text(
            'Complete your first check-in',
            style: AppTypography.bodyMedium.copyWith(
              color: AppColors.textTertiary,
            ),
          ),
        ],
      ),
    );
  }
}

/// Quick actions section
class _QuickActionsSection extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Quick Actions',
          style: AppTypography.titleMedium,
        ),
        const SizedBox(height: AppTheme.spacingMedium),
        Row(
          children: [
            Expanded(
              child: _ActionButton(
                icon: Icons.mic,
                label: 'Check In',
                onPressed: () => context.push(AppRoutes.checkIn),
              ),
            ),
            const SizedBox(width: AppTheme.spacingMedium),
            Expanded(
              child: _ActionButton(
                icon: Icons.history,
                label: 'History',
                onPressed: () => context.push(AppRoutes.history),
              ),
            ),
          ],
        ),
      ],
    );
  }
}

/// Action button with neuromorphic style
class _ActionButton extends StatelessWidget {
  const _ActionButton({
    required this.icon,
    required this.label,
    required this.onPressed,
  });
  final IconData icon;
  final String label;
  final VoidCallback onPressed;

  @override
  Widget build(BuildContext context) {
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onPressed,
        borderRadius: BorderRadius.circular(AppTheme.radiusMedium),
        child: Container(
          padding: const EdgeInsets.all(AppTheme.spacingMedium),
          decoration: AppTheme.neuromorphicDecoration(),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                icon,
                size: 32,
                color: AppColors.primary,
              ),
              const SizedBox(height: AppTheme.spacingSmall),
              Text(
                label,
                style: AppTypography.labelLarge,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Recent check-ins card
class _RecentCheckInsCard extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(AppTheme.spacingMedium),
      decoration: AppTheme.neuromorphicDecoration(),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            mainAxisAlignment: MainAxisAlignment.spaceBetween,
            children: [
              const Text(
                'Recent Check-Ins',
                style: AppTypography.titleMedium,
              ),
              TextButton(
                onPressed: () => context.push(AppRoutes.history),
                child: const Text('See All'),
              ),
            ],
          ),
          const SizedBox(height: AppTheme.spacingMedium),
          // Placeholder for empty state
          Center(
            child: Padding(
              padding: const EdgeInsets.symmetric(
                vertical: AppTheme.spacingLarge,
              ),
              child: Column(
                children: [
                  const Icon(
                    Icons.inbox_outlined,
                    size: 48,
                    color: AppColors.textTertiary,
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  Text(
                    'No check-ins yet',
                    style: AppTypography.bodyMedium.copyWith(
                      color: AppColors.textTertiary,
                    ),
                  ),
                  const SizedBox(height: AppTheme.spacingSmall),
                  const Text(
                    'Start your first check-in to see your history',
                    style: AppTypography.bodySmall,
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}
