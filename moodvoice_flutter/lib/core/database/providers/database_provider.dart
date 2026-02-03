import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/daos/user_profile_dao.dart';

/// Provider for the main application database
/// Singleton instance for database access throughout the app
final appDatabaseProvider = Provider<AppDatabase>((ref) {
  final database = AppDatabase();

  // Close the database when the provider is disposed
  ref.onDispose(() => database.close());

  return database;
});

/// Provider for UserProfileDao
final userProfileDaoProvider = Provider<UserProfileDao>((ref) {
  final database = ref.watch(appDatabaseProvider);
  return database.userProfileDao;
});
