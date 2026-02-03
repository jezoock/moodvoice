import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/features/home/presentation/screens/home_screen.dart';

/// Route paths for the app
abstract final class AppRoutes {
  static const String home = '/';
  static const String onboarding = '/onboarding';
  static const String auth = '/auth';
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
  return GoRouter(
    navigatorKey: rootNavigatorKey,
    debugLogDiagnostics: true,
    initialLocation: AppRoutes.home,
    routes: [
      // Home/Dashboard route
      GoRoute(
        path: AppRoutes.home,
        name: 'home',
        builder: (context, state) => const HomeScreen(),
      ),

      // Placeholder routes - to be implemented in subsequent stories
      // Onboarding flow (Stories 1.3-1.8)
      GoRoute(
        path: AppRoutes.onboarding,
        name: 'onboarding',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'Onboarding',
          description: 'Coming in Stories 1.3-1.8',
        ),
      ),

      // Authentication (Story 1.2)
      GoRoute(
        path: AppRoutes.auth,
        name: 'auth',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'Authentication',
          description: 'Coming in Story 1.2',
        ),
      ),

      // Voice check-in (Epic 2)
      GoRoute(
        path: AppRoutes.checkIn,
        name: 'checkIn',
        builder: (context, state) => const _PlaceholderScreen(
          title: 'Voice Check-In',
          description: 'Coming in Epic 2',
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

    // Route guards placeholder (for future auth checks)
    redirect: (context, state) {
      // TODO: Implement auth redirect logic in Story 1.2
      // Check if user is authenticated
      // If not authenticated and not on auth/onboarding route, redirect to auth
      return null;
    },
  );
});

/// Placeholder screen for routes not yet implemented
class _PlaceholderScreen extends StatelessWidget {
  final String title;
  final String description;

  const _PlaceholderScreen({
    required this.title,
    required this.description,
  });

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
