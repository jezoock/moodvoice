import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/app.dart';
import 'package:moodvoice_flutter/core/providers/serverpod_client_provider.dart';
import 'package:moodvoice_flutter/features/check_in/data/cloud_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';

/// MoodVoice app entry point
/// Per NFR2: Minimal initialization to achieve <2s cold start
void main() {
  // Ensure Flutter bindings are initialized
  WidgetsFlutterBinding.ensureInitialized();

  // Set preferred orientations (portrait only for mobile)
  SystemChrome.setPreferredOrientations([
    DeviceOrientation.portraitUp,
    DeviceOrientation.portraitDown,
  ]);

  // Set system UI overlay style for dark theme
  SystemChrome.setSystemUIOverlayStyle(
    const SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: Brightness.light,
      systemNavigationBarColor: Colors.black,
      systemNavigationBarIconBrightness: Brightness.light,
    ),
  );

  // Run the app with Riverpod ProviderScope
  // Override cloudCheckInApiProvider with real Serverpod client (Story 2.3)
  runApp(
    ProviderScope(
      overrides: [
        cloudCheckInApiProvider.overrideWith((ref) {
          final client = ref.watch(serverpodClientProvider);
          return ServerpodCloudCheckInApi(client);
        }),
      ],
      child: const MoodVoiceApp(),
    ),
  );
}
