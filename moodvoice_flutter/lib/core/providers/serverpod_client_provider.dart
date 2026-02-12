import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_client/moodvoice_client.dart';

/// Server URL for development.
/// In production, this should be loaded from environment/config.
const _defaultServerUrl = 'http://localhost:8085/';

/// Provider for the Serverpod Client (Story 2.3, Task 7).
/// Override at app startup with a configured Client instance
/// if a different URL or auth manager is needed.
final serverpodClientProvider = Provider<Client>((ref) {
  return Client(
    _defaultServerUrl,
    connectionTimeout: const Duration(seconds: 5),
  );
});
