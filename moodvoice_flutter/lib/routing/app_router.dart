import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/features/auth/presentation/screens/auth_method_selection_screen.dart';
import 'package:moodvoice_flutter/features/check_in/presentation/screens/voice_check_in_screen.dart';
import 'package:moodvoice_flutter/features/auth/presentation/screens/auth_screen.dart';
import 'package:moodvoice_flutter/features/auth/presentation/screens/biometric_setup_screen.dart';
import 'package:moodvoice_flutter/features/auth/presentation/screens/pin_setup_screen.dart';
import 'package:moodvoice_flutter/features/auth/providers/auth_providers.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/biometric_consent_screen.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/consent_summary_screen.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/research_consent_screen.dart';
import 'package:moodvoice_flutter/features/consent/providers/consent_providers.dart';
import 'package:moodvoice_flutter/features/guided_check_in/presentation/screens/guided_check_in_screen.dart';
import 'package:moodvoice_flutter/features/guided_check_in/providers/guided_check_in_providers.dart';
import 'package:moodvoice_flutter/features/home/presentation/screens/home_screen.dart';
import 'package:moodvoice_flutter/features/onboarding/presentation/screens/onboarding_flow_screen.dart';
import 'package:moodvoice_flutter/features/onboarding/providers/onboarding_completion_provider.dart';
import 'package:moodvoice_flutter/features/trusted_circle/presentation/screens/trusted_circle_setup_screen.dart';
import 'package:moodvoice_flutter/features/trusted_circle/providers/trusted_circle_providers.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/presentation/screens/wellness_disclaimers_screen.dart';
import 'package:moodvoice_flutter/features/wellness_disclaimers/providers/wellness_disclaimers_providers.dart';

/// Route paths for the app
abstract final class AppRoutes {
  static const String home = '/';

  // Onboarding routes (Story 1.3)
  static const String onboarding = '/onboarding';
  static const String onboardingWelcome = '/onboarding/welcome';
  static const String onboardingVoiceAnalysis = '/onboarding/voice-analysis';
  static const String onboardingProcessing = '/onboarding/processing';

  // Consent routes (Story 1.4, 1.5)
  static const String consent = '/consent';
  static const String consentSummary = '/consent/summary';
  static const String consentResearch = '/consent/research';

  // Trusted Circle routes (Story 1.6)
  static const String trustedCircleSetup = '/trusted-circle/setup';

  // Wellness Disclaimers routes (Story 1.7)
  static const String wellnessDisclaimers = '/onboarding/disclaimers';

  // Guided First Check-In route (Story 1.8)
  static const String guidedFirstCheckIn = '/onboarding/first-check-in';

  // Auth routes (Story 1.2)
  static const String auth = '/auth';
  static const String authSetup = '/auth/setup';
  static const String authSetupBiometric = '/auth/setup/biometric';
  static const String authSetupPin = '/auth/setup/pin';

  static const String checkIn = '/check-in';
  static const String history = '/history';
  static const String settings = '/settings';
  static const String crisis = '/crisis';
}

/// Global navigation key for navigator access
final rootNavigatorKey = GlobalKey<NavigatorState>();

/// GoRouter provider for app routing
/// Per architecture.md: GoRouter with declarative patterns
final appRouterProvider = Provider<GoRouter>((ref) {
  // Watch auth state for redirects
  final authState = ref.watch(authStateProvider);

  // Watch onboarding completion state (Story 1.3)
  final onboardingComplete = ref.watch(asyncIsWelcomeFlowCompleteProvider);

  // Watch consent state (Story 1.4) - only if sharedPreferencesProvider is initialized
  // Note: hasValidConsentProvider is synchronous once initialized
  bool hasConsent;
  bool hasResearchConsent;
  bool hasTrustedCircleSetup;
  bool hasDisclaimersAcknowledged;
  bool hasCompletedFirstCheckIn;
  try {
    hasConsent = ref.watch(hasValidConsentProvider);
    hasResearchConsent = ref.watch(hasResearchConsentProvider);
    hasTrustedCircleSetup = ref.watch(hasTrustedCircleSetupProvider);
    hasDisclaimersAcknowledged = ref.watch(hasDisclaimersAcknowledgedProvider);
    hasCompletedFirstCheckIn = ref.watch(hasCompletedFirstCheckInProvider);
  } on Object {
    // Provider not yet initialized, assume no consent
    hasConsent = false;
    hasResearchConsent = false;
    hasTrustedCircleSetup = false;
    hasDisclaimersAcknowledged = false;
    hasCompletedFirstCheckIn = false;
  }

  return GoRouter(
    navigatorKey: rootNavigatorKey,
    debugLogDiagnostics: true,
    initialLocation: AppRoutes.home,
    refreshListenable: _AuthAndOnboardingRefreshNotifier(ref),
    routes: [
      // Home/Dashboard route
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      // Onboarding flow (Story 1.3)
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => OnboardingFlowScreen(
          onComplete: () {
            // Navigate to consent screen after onboarding (Story 1.4)
            GoRouter.of(context).go(AppRoutes.consent);
          },
        ),
      ),

      // Consent screen (Story 1.4)
      GoRoute(
        path: AppRoutes.consent,
        name: 'consent',
        builder: (context, state) => BiometricConsentScreen(
          onBack: () => GoRouter.of(context).go(AppRoutes.onboarding),
          onConsentGranted: (ProcessingPreference preference) async {
            // Save consent using the provider
            final container = ProviderScope.containerOf(context);
            final record = await container.read(
              grantConsentProvider(preference).future,
            );
            // Navigate to summary with the consent record
            if (context.mounted) {
              GoRouter.of(context).go(
                AppRoutes.consentSummary,
                extra: record,
              );
            }
          },
        ),
      ),

      // Consent summary screen (Story 1.4)
      GoRoute(
        path: AppRoutes.consentSummary,
        name: 'consentSummary',
        builder: (context, state) {
          // Get consent record from extra or create a default one
          final record = state.extra as ConsentRecord? ??
              ConsentRecord.now(preference: ProcessingPreference.edge);
          return ConsentSummaryScreen(
            consentRecord: record,
            onContinue: () {
              // Navigate to research consent (Story 1.5)
              GoRouter.of(context).go(AppRoutes.consentResearch);
            },
          );
        },
      ),

      // Research consent screen (Story 1.5)
      GoRoute(
        path: AppRoutes.consentResearch,
        name: 'consentResearch',
        builder: (context, state) {
          return ResearchConsentScreen(
            onBack: () => GoRouter.of(context).go(AppRoutes.consentSummary),
            onChoiceMade: ({required bool isOptedIn}) async {
              // Save research consent using the provider
              final container = ProviderScope.containerOf(context);
              await container.read(
                saveResearchConsentProvider(isOptedIn).future,
              );
              // Navigate to Trusted Circle setup (Story 1.6)
              if (context.mounted) {
                GoRouter.of(context).go(AppRoutes.trustedCircleSetup);
              }
            },
          );
        },
      ),

      // Trusted Circle setup screen (Story 1.6)
      GoRoute(
        path: AppRoutes.trustedCircleSetup,
        name: 'trustedCircleSetup',
        builder: (context, state) {
          return TrustedCircleSetupScreen(
            onBack: () => GoRouter.of(context).go(AppRoutes.consentResearch),
            onComplete: (contacts) {
              // Navigate to wellness disclaimers (Story 1.7)
              GoRouter.of(context).go(AppRoutes.wellnessDisclaimers);
            },
            onSkip: () {
              // Navigate to wellness disclaimers (Story 1.7)
              GoRouter.of(context).go(AppRoutes.wellnessDisclaimers);
            },
          );
        },
      ),

      // Wellness Disclaimers screen (Story 1.7)
      GoRoute(
        path: AppRoutes.wellnessDisclaimers,
        name: 'wellnessDisclaimers',
        builder: (context, state) {
          return WellnessDisclaimersScreen(
            onBack: () => GoRouter.of(context).go(AppRoutes.trustedCircleSetup),
            onContinue: () {
              // Navigate to guided first check-in (Story 1.8)
              GoRouter.of(context).go(AppRoutes.guidedFirstCheckIn);
            },
          );
        },
      ),

      // Guided First Check-In screen (Story 1.8)
      GoRoute(
        path: AppRoutes.guidedFirstCheckIn,
        name: 'guidedFirstCheckIn',
        builder: (context, state) {
          return GuidedCheckInScreen(
            onBack: () =>
                GoRouter.of(context).go(AppRoutes.wellnessDisclaimers),
            onComplete: () {
              // Navigate to home after first check-in
              GoRouter.of(context).go(AppRoutes.home);
            },
          );
        },
      ),

      // Authentication routes (Story 1.2)
      GoRoute(
        path: AppRoutes.auth,
        name: 'auth',
        builder: (context, state) => const AuthScreen(),
      ),

      GoRoute(
        path: AppRoutes.authSetup,
        name: 'authSetup',
        builder: (context, state) => const AuthMethodSelectionScreen(),
      ),

      GoRoute(
        path: AppRoutes.authSetupBiometric,
        name: 'authSetupBiometric',
        builder: (context, state) => const BiometricSetupScreen(),
      ),

      GoRoute(
        path: AppRoutes.authSetupPin,
        name: 'authSetupPin',
        builder: (context, state) => const PinSetupScreen(),
      ),

      // Voice check-in (Story 2.1)
      GoRoute(
        path: AppRoutes.checkIn,
        name: 'checkIn',
        builder: (context, state) => VoiceCheckInScreen(
          onBack: () => GoRouter.of(context).go(AppRoutes.home),
        ),
      ),

      // Check-in history (Epic 3)
      GoRoute(
        path: AppRoutes.history,
        name: 'history',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'History',
          description: 'Coming in Epic 3',
        ),
      ),

      // Settings (Epic 5, 6)
      GoRoute(
        path: AppRoutes.settings,
        name: 'settings',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'Settings',
          description: 'Coming in Epics 5 & 6',
        ),
      ),

      // Crisis resources (Epic 4) - always accessible
      GoRoute(
        path: AppRoutes.crisis,
        name: 'crisis',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'Crisis Resources',
          description: 'Coming in Epic 4',
        ),
      ),
    ],

    // Error handler for unknown routes
    errorBuilder: (context, state) => Scaffold(
      body: Center(
        child: Text('Route not found: ${state.uri}'),
      ),
    ),

    // Route guards - auth and onboarding redirect logic (Story 1.2, 1.3)
    redirect: (context, state) {
      final currentPath = state.uri.path;

      // Crisis route is always accessible
      if (currentPath == AppRoutes.crisis) {
        return null;
      }

      // Auth setup routes don't need redirect logic
      if (currentPath.startsWith('/auth/setup')) {
        return null;
      }

      // Get auth state
      final authData = authState.valueOrNull;

      // If auth state is loading, don't redirect yet
      if (authState.isLoading) {
        return null;
      }

      // No profile exists -> redirect to auth setup
      if (authData == null) {
        if (currentPath == AppRoutes.authSetup ||
            currentPath.startsWith('/auth/setup')) {
          return null;
        }
        return AppRoutes.authSetup;
      }

      // Profile exists but not authenticated -> redirect to auth
      if (!authData.isAuthenticated) {
        if (currentPath == AppRoutes.auth) {
          return null;
        }
        return AppRoutes.auth;
      }

      // Authenticated user trying to access auth routes -> redirect based on onboarding
      if (currentPath.startsWith('/auth')) {
        // Check onboarding completion (Story 1.3, Task 7.2)
        final isOnboardingDone = onboardingComplete.valueOrNull ?? false;
        if (isOnboardingDone) {
          return AppRoutes.home;
        }
        return AppRoutes.onboarding;
      }

      // Authenticated user - check onboarding completion (Story 1.3, Task 7.2)
      if (!onboardingComplete.isLoading) {
        final isOnboardingDone = onboardingComplete.valueOrNull ?? false;

        // Onboarding routes are accessible during onboarding
        if (currentPath.startsWith('/onboarding')) {
          return null;
        }

        // Consent, trusted circle, and disclaimers routes are accessible after onboarding
        if (currentPath.startsWith('/consent') ||
            currentPath.startsWith('/trusted-circle') ||
            currentPath == AppRoutes.wellnessDisclaimers) {
          // But only if onboarding is done
          if (!isOnboardingDone) {
            return AppRoutes.onboarding;
          }
          return null;
        }

        // Not completed onboarding -> redirect to onboarding
        if (!isOnboardingDone) {
          return AppRoutes.onboarding;
        }

        // Onboarding done but no consent -> redirect to consent (Story 1.4)
        if (!hasConsent) {
          return AppRoutes.consent;
        }

        // Biometric consent done but no research consent -> redirect (Story 1.5)
        if (!hasResearchConsent) {
          return AppRoutes.consentResearch;
        }

        // Research consent done but no Trusted Circle setup -> redirect (Story 1.6)
        if (!hasTrustedCircleSetup) {
          return AppRoutes.trustedCircleSetup;
        }

        // Trusted Circle done but no disclaimers acknowledged -> redirect (Story 1.7)
        if (!hasDisclaimersAcknowledged) {
          return AppRoutes.wellnessDisclaimers;
        }

        // Disclaimers done but first check-in not completed -> redirect (Story 1.8)
        if (!hasCompletedFirstCheckIn) {
          return AppRoutes.guidedFirstCheckIn;
        }
      }

      // No redirect needed
      return null;
    },
  );
});

/// Refresh notifier for GoRouter to react to auth, onboarding, and consent state changes
class _AuthAndOnboardingRefreshNotifier extends ChangeNotifier {
  _AuthAndOnboardingRefreshNotifier(this._ref) {
    // Listen to auth state changes (Story 1.2)
    _ref
      ..listen(authStateProvider, (_, __) {
        notifyListeners();
      })
      // Listen to onboarding completion state changes (Story 1.3)
      ..listen(asyncIsWelcomeFlowCompleteProvider, (_, __) {
        notifyListeners();
      });

    // Listen to consent state changes (Story 1.4, 1.5, 1.6)
    // Note: consent providers require sharedPreferencesProvider to be initialized
    try {
      _ref
        ..listen(hasValidConsentProvider, (_, __) {
          notifyListeners();
        })
        // Listen to research consent changes (Story 1.5)
        ..listen(hasResearchConsentProvider, (_, __) {
          notifyListeners();
        })
        // Listen to Trusted Circle setup changes (Story 1.6)
        ..listen(hasTrustedCircleSetupProvider, (_, __) {
          notifyListeners();
        })
        // Listen to disclaimers acknowledgment changes (Story 1.7)
        ..listen(hasDisclaimersAcknowledgedProvider, (_, __) {
          notifyListeners();
        })
        // Listen to first check-in completion changes (Story 1.8)
        ..listen(hasCompletedFirstCheckInProvider, (_, __) {
          notifyListeners();
        });
    } on Object {
      // Provider not yet initialized, will be handled later
    }
  }

  final Ref _ref;
}

/// Placeholder screen for routes not yet implemented
class _PlaceholderScreen extends StatelessWidget {
  const _PlaceholderScreen({
    required this.title,
    required this.description,
  });

  final String title;
  final String description;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(title),
      ),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                Icons.construction,
                size: 64,
                color: Theme.of(context).colorScheme.primary,
              ),
              const SizedBox(height: 24),
              Text(
                title,
                style: Theme.of(context).textTheme.headlineMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 8),
              Text(
                description,
                style: Theme.of(context).textTheme.bodyLarge,
                textAlign: TextAlign.center,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
