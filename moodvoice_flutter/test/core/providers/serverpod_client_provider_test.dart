import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_client/moodvoice_client.dart';
import 'package:moodvoice_flutter/core/providers/serverpod_client_provider.dart';
import 'package:moodvoice_flutter/features/check_in/data/cloud_processing_service.dart';
import 'package:moodvoice_flutter/features/check_in/providers/edge_processing_providers.dart';

void main() {
  group('Serverpod Client Provider', () {
    test('creates a Client instance', () {
      final container = ProviderContainer();
      addTearDown(container.dispose);

      final client = container.read(serverpodClientProvider);
      expect(client, isA<Client>());
    });

    test('cloudCheckInApiProvider can be overridden with ServerpodCloudCheckInApi', () {
      final container = ProviderContainer(
        overrides: [
          cloudCheckInApiProvider.overrideWith((ref) {
            final client = ref.watch(serverpodClientProvider);
            return ServerpodCloudCheckInApi(client);
          }),
        ],
      );
      addTearDown(container.dispose);

      final api = container.read(cloudCheckInApiProvider);
      expect(api, isA<ServerpodCloudCheckInApi>());
    });

    test('cloudProcessingServiceProvider resolves when API is overridden', () {
      final container = ProviderContainer(
        overrides: [
          cloudCheckInApiProvider.overrideWith((ref) {
            final client = ref.watch(serverpodClientProvider);
            return ServerpodCloudCheckInApi(client);
          }),
        ],
      );
      addTearDown(container.dispose);

      final service = container.read(cloudProcessingServiceProvider);
      expect(service, isA<CloudProcessingService>());
    });
  });
}
