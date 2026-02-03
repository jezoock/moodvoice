import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/theme/app_theme.dart';
import 'package:moodvoice_flutter/routing/app_router.dart';

/// MoodVoice app root widget
/// Per UX spec: Custom neuromorphic design (no Material/Cupertino defaults)
/// Uses GoRouter for declarative routing
class MoodVoiceApp extends ConsumerWidget {
  const MoodVoiceApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final router = ref.watch(appRouterProvider);

    return MaterialApp.router(
      title: 'MoodVoice',
      debugShowCheckedModeBanner: false,

      // Custom dark theme (per UX spec: dark-first)
      theme: AppTheme.darkTheme,
      darkTheme: AppTheme.darkTheme,
      themeMode: ThemeMode.dark,

      // GoRouter configuration
      routerConfig: router,

      // Per NFR29/WCAG 2.1 AA: Support system text scaling up to 200%
      // Do NOT disable text scaling - accessibility requirement
      builder: (context, child) {
        // Clamp text scaling to max 2.0 to prevent layout overflow
        // while still supporting accessibility needs
        final mediaQuery = MediaQuery.of(context);
        final clampedTextScaler = mediaQuery.textScaler.clamp(
          minScaleFactor: 0.8,
          maxScaleFactor: 2.0,
        );
        return MediaQuery(
          data: mediaQuery.copyWith(textScaler: clampedTextScaler),
          child: child ?? const SizedBox.shrink(),
        );
      },
    );
  }
}
