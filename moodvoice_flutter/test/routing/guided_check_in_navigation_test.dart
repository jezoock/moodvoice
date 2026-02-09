import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/routing/app_router.dart';

void main() {
  group('Guided Check-In Navigation', () {
    test('AppRoutes has guidedFirstCheckIn constant', () {
      expect(AppRoutes.guidedFirstCheckIn, equals('/onboarding/first-check-in'));
    });

    test('route path follows onboarding convention', () {
      // Should be under /onboarding/ path
      expect(
        AppRoutes.guidedFirstCheckIn.startsWith('/onboarding/'),
        isTrue,
      );
    });
  });
}
