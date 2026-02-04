import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/consent_record.dart';
import 'package:moodvoice_flutter/features/consent/domain/models/processing_preference.dart';
import 'package:moodvoice_flutter/features/consent/presentation/screens/consent_summary_screen.dart';

void main() {
  group('ConsentSummaryScreen', () {
    late bool onContinueCalled;
    late ConsentRecord testRecord;

    setUp(() {
      onContinueCalled = false;
      testRecord = ConsentRecord(
        preference: ProcessingPreference.edge,
        grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 0),
      );
    });

    Widget buildTestWidget({ConsentRecord? record}) {
      return MaterialApp(
        home: ConsentSummaryScreen(
          consentRecord: record ?? testRecord,
          onContinue: () => onContinueCalled = true,
        ),
      );
    }

    group('content rendering', () {
      testWidgets('displays title', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text("You're All Set"), findsOneWidget);
      });

      testWidgets('displays privacy choice saved message', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('privacy choice'), findsOneWidget);
      });

      testWidgets('displays edge preference summary', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('On-Device'), findsOneWidget);
      });

      testWidgets('displays cloud preference summary', (tester) async {
        final cloudRecord = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 0),
        );
        await tester.pumpWidget(buildTestWidget(record: cloudRecord));
        await tester.pumpAndSettle();

        expect(find.textContaining('Cloud'), findsOneWidget);
      });

      testWidgets('displays timestamp', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        // Should show formatted date
        expect(find.textContaining('2026'), findsOneWidget);
      });

      testWidgets('displays settings change reminder', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('change'), findsWidgets);
      });

      testWidgets('displays continue button', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.text('Continue'), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('continue button calls onContinue', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        await tester.tap(find.text('Continue'));
        await tester.pumpAndSettle();

        expect(onContinueCalled, isTrue);
      });
    });

    group('edge preference details', () {
      testWidgets('shows edge description', (tester) async {
        await tester.pumpWidget(buildTestWidget());
        await tester.pumpAndSettle();

        expect(find.textContaining('never leave'), findsOneWidget);
      });
    });

    group('cloud preference details', () {
      testWidgets('shows cloud description', (tester) async {
        final cloudRecord = ConsentRecord(
          preference: ProcessingPreference.cloud,
          grantedAt: DateTime.utc(2026, 2, 3, 10, 15, 0),
        );
        await tester.pumpWidget(buildTestWidget(record: cloudRecord));
        await tester.pumpAndSettle();

        expect(find.textContaining('accurate'), findsOneWidget);
      });
    });
  });
}
