import 'package:drift/drift.dart';
import 'package:moodvoice_flutter/core/database/app_database.dart';
import 'package:moodvoice_flutter/core/database/tables/user_profiles.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart'
    as domain;

part 'user_profile_dao.g.dart';

/// Data Access Object for user profiles
/// Handles all database operations for the UserProfiles table
@DriftAccessor(tables: [UserProfiles])
class UserProfileDao extends DatabaseAccessor<AppDatabase>
    with _$UserProfileDaoMixin {
  UserProfileDao(super.db);

  /// Create a new user profile
  Future<void> createProfile({
    required String id,
    required String authMethod,
  }) async {
    await into(userProfiles).insert(
      UserProfilesCompanion.insert(
        id: id,
        authMethod: authMethod,
        createdAt: DateTime.now(),
      ),
    );
  }

  /// Get the current user profile (there should only be one for local-only auth)
  Future<UserProfile?> getProfile() async {
    return (select(userProfiles)..limit(1)).getSingleOrNull();
  }

  /// Get user profile by ID
  Future<UserProfile?> getProfileById(String id) async {
    return (select(userProfiles)..where((t) => t.id.equals(id)))
        .getSingleOrNull();
  }

  /// Update the last authentication timestamp
  Future<void> updateLastAuth(String id) async {
    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      UserProfilesCompanion(
        lastAuthAt: Value(DateTime.now()),
      ),
    );
  }

  /// Increment failed authentication attempts
  /// Returns the new count
  Future<int> incrementFailedAttempts(String id) async {
    final profile = await getProfileById(id);
    if (profile == null) return 0;

    final newCount = profile.failedAttempts + 1;

    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      UserProfilesCompanion(
        failedAttempts: Value(newCount),
      ),
    );

    return newCount;
  }

  /// Reset failed authentication attempts to zero
  Future<void> resetFailedAttempts(String id) async {
    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      const UserProfilesCompanion(
        failedAttempts: Value(0),
        lockedUntil: Value(null),
      ),
    );
  }

  /// Set a lockout period for the user
  Future<void> setLockout(String id, Duration duration) async {
    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      UserProfilesCompanion(
        lockedUntil: Value(DateTime.now().add(duration)),
      ),
    );
  }

  /// Clear the lockout (unlock the user)
  Future<void> clearLockout(String id) async {
    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      const UserProfilesCompanion(
        lockedUntil: Value(null),
      ),
    );
  }

  /// Update the authentication method
  Future<void> updateAuthMethod(String id, String authMethod) async {
    await (update(userProfiles)..where((t) => t.id.equals(id))).write(
      UserProfilesCompanion(
        authMethod: Value(authMethod),
      ),
    );
  }

  /// Delete user profile (for data reset)
  Future<void> deleteProfile(String id) async {
    await (delete(userProfiles)..where((t) => t.id.equals(id))).go();
  }

  /// Check if a profile exists
  Future<bool> hasProfile() async {
    final count = await (selectOnly(userProfiles)
          ..addColumns([userProfiles.id.count()]))
        .map((row) => row.read(userProfiles.id.count()))
        .getSingle();
    return (count ?? 0) > 0;
  }

  /// Convert database model to domain model
  domain.UserProfile toDomainModel(UserProfile dbProfile) {
    return domain.UserProfile(
      id: dbProfile.id,
      authMethod: dbProfile.authMethod == 'biometric'
          ? domain.AuthMethod.biometric
          : domain.AuthMethod.pin,
      createdAt: dbProfile.createdAt,
      lastAuthAt: dbProfile.lastAuthAt,
      failedAttempts: dbProfile.failedAttempts,
      lockedUntil: dbProfile.lockedUntil,
    );
  }
}
