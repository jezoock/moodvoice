import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';

/// Provider for SecureStorageService
/// Singleton instance for secure storage access
final secureStorageServiceProvider = Provider<SecureStorageService>((ref) {
  return SecureStorageService();
});
