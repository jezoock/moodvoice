import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/app.dart';
import 'package:moodvoice_flutter/features/home/presentation/screens/home_screen.dart';

void main() {
  group('MoodVoiceApp', () {
    testWidgets('renders without crashing', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MoodVoiceApp(),
        ),
      );

      // Verify app title is present
      expect(find.text('MoodVoice'), findsOneWidget);
    });

    testWidgets('displays home screen as initial route', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MoodVoiceApp(),
        ),
      );

      // Verify home screen elements are present
      expect(find.text('Your Readiness Score'), findsOneWidget);
      expect(find.text('Quick Actions'), findsOneWidget);
    });

    testWidgets('respects dark theme', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MoodVoiceApp(),
        ),
      );

      // Find MaterialApp and verify dark theme
      final materialApp = tester.widget<MaterialApp>(
        find.byType(MaterialApp),
      );
      expect(materialApp.themeMode, ThemeMode.dark);
    });
  });

  group('HomeScreen', () {
    testWidgets('displays readiness score placeholder', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      expect(find.text('Your Readiness Score'), findsOneWidget);
      expect(find.text('--'), findsOneWidget);
      expect(find.text('Complete your first check-in'), findsOneWidget);
    });

    testWidgets('displays quick action buttons', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      expect(find.text('Check In'), findsOneWidget);
      expect(find.text('History'), findsOneWidget);
      expect(find.byIcon(Icons.mic), findsOneWidget);
      expect(find.byIcon(Icons.history), findsOneWidget);
    });

    testWidgets('displays recent check-ins section', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      expect(find.text('Recent Check-Ins'), findsOneWidget);
      expect(find.text('No check-ins yet'), findsOneWidget);
    });

    testWidgets('has crisis resources button in app bar', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      // Crisis button should always be visible (FR22)
      expect(find.byIcon(Icons.emergency), findsOneWidget);
    });

    testWidgets('has settings button in app bar', (tester) async {
      await tester.pumpWidget(
        const ProviderScope(
          child: MaterialApp(
            home: HomeScreen(),
          ),
        ),
      );

      expect(find.byIcon(Icons.settings_outlined), findsOneWidget);
    });
  });
}
