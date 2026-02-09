import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:moodvoice_flutter/core/database/providers/database_provider.dart';
import 'package:moodvoice_flutter/core/services/providers/secure_storage_provider.dart';
import 'package:moodvoice_flutter/core/services/secure_storage_service.dart';
import 'package:moodvoice_flutter/features/auth/data/biometric_auth_service.dart';
import 'package:moodvoice_flutter/features/auth/data/pin_auth_service.dart';
import 'package:moodvoice_flutter/features/auth/data/session_service.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart';
import 'package:moodvoice_flutter/features/auth/domain/use_cases/setup_biometric_auth.dart'
    show BiometricType;
import 'package:moodvoice_flutter/features/auth/presentation/screens/auth_screen.dart';
import 'package:uuid/uuid.dart';

/// Provider for BiometricAuthService
final biometricAuthServiceProvider = Provider<BiometricAuthService>((ref) {
  return BiometricAuthService();
});

/// Provider for PinAuthService
final pinAuthServiceProvider = Provider<PinAuthService>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return PinAuthService(secureStorage: secureStorage);
});

/// Provider for SessionService
final sessionServiceProvider = Provider<SessionService>((ref) {
  final secureStorage = ref.watch(secureStorageServiceProvider);
  return SessionService(secureStorage: secureStorage);
});

/// Main authentication state provider
/// Manages the authentication lifecycle for the app
final authStateProvider =
    AsyncNotifierProvider<AuthStateNotifier, AuthStateData?>(() {
  return AuthStateNotifier();
});

/// Authentication state data (different from domain AuthStatus)
class AuthStateData {
  const AuthStateData({
    required this.userId,
    required this.authMethod,
    required this.isAuthenticated,
  });
  final String userId;
  final AuthMethod authMethod;
  final bool isAuthenticated;

  AuthStateData copyWith({
    String? userId,
    AuthMethod? authMethod,
    bool? isAuthenticated,
  }) {
    return AuthStateData(
      userId: userId ?? this.userId,
      authMethod: authMethod ?? this.authMethod,
      isAuthenticated: isAuthenticated ?? this.isAuthenticated,
    );
  }
}

/// Notifier for authentication state
class AuthStateNotifier extends AsyncNotifier<AuthStateData?> {
  @override
  Future<AuthStateData?> build() async {
    return _loadAuthState();
  }

  /// Load existing auth state from storage
  Future<AuthStateData?> _loadAuthState() async {
    final userProfileDao = ref.read(userProfileDaoProvider);
    final sessionService = ref.read(sessionServiceProvider);

    final hasProfile = await userProfileDao.hasProfile();
    if (!hasProfile) {
      return null;
    }

    final dbProfile = await userProfileDao.getProfile();
    if (dbProfile == null) {
      return null;
    }

    final sessionStatus = await sessionService.getSessionStatus();

    return AuthStateData(
      userId: dbProfile.id,
      authMethod: dbProfile.authMethod == 'biometric'
          ? AuthMethod.biometric
          : AuthMethod.pin,
      isAuthenticated: sessionStatus.isValid,
    );
  }

  /// Set up biometric authentication for a new user
  Future<void> setupBiometric() async {
    state = const AsyncValue.loading();

    try {
      final biometricService = ref.read(biometricAuthServiceProvider);
      final result = await biometricService.authenticate();

      if (result is! BiometricAuthSuccess) {
        throw result;
      }

      // Create user profile
      final userId = const Uuid().v4();
      final userProfileDao = ref.read(userProfileDaoProvider);

      await userProfileDao.createProfile(
        id: userId,
        authMethod: 'biometric',
      );

      // Store auth method preference
      final secureStorage = ref.read(secureStorageServiceProvider);
      await secureStorage.write(
        key: SecureStorageKeys.authMethod,
        value: 'biometric',
      );
      await secureStorage.write(
        key: SecureStorageKeys.userId,
        value: userId,
      );

      // Create session
      final sessionService = ref.read(sessionServiceProvider);
      await sessionService.createSession();

      state = AsyncValue.data(
        AuthStateData(
          userId: userId,
          authMethod: AuthMethod.biometric,
          isAuthenticated: true,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Set up PIN authentication for a new user
  Future<void> setupPin(String pin) async {
    state = const AsyncValue.loading();

    try {
      final pinService = ref.read(pinAuthServiceProvider);
      final result = await pinService.setupPin(pin);

      if (result is! PinSetupSuccess) {
        throw result;
      }

      // Create user profile
      final userId = const Uuid().v4();
      final userProfileDao = ref.read(userProfileDaoProvider);

      await userProfileDao.createProfile(
        id: userId,
        authMethod: 'pin',
      );

      // Store auth method preference
      final secureStorage = ref.read(secureStorageServiceProvider);
      await secureStorage.write(
        key: SecureStorageKeys.authMethod,
        value: 'pin',
      );
      await secureStorage.write(
        key: SecureStorageKeys.userId,
        value: userId,
      );

      // Create session
      final sessionService = ref.read(sessionServiceProvider);
      await sessionService.createSession();

      state = AsyncValue.data(
        AuthStateData(
          userId: userId,
          authMethod: AuthMethod.pin,
          isAuthenticated: true,
        ),
      );
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Authenticate with biometrics (returning user)
  Future<void> authenticate() async {
    final currentState = state.value;
    if (currentState == null) {
      throw StateError('No user profile found');
    }

    if (currentState.authMethod != AuthMethod.biometric) {
      throw StateError('User is not set up for biometric auth');
    }

    state = const AsyncValue.loading();

    try {
      final biometricService = ref.read(biometricAuthServiceProvider);
      final result = await biometricService.authenticate();

      if (result is! BiometricAuthSuccess) {
        throw result;
      }

      // Update last auth time
      final userProfileDao = ref.read(userProfileDaoProvider);
      await userProfileDao.updateLastAuth(currentState.userId);
      await userProfileDao.resetFailedAttempts(currentState.userId);

      // Create new session
      final sessionService = ref.read(sessionServiceProvider);
      await sessionService.createSession();

      state = AsyncValue.data(currentState.copyWith(isAuthenticated: true));
    } catch (e, st) {
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Authenticate with PIN (returning user)
  Future<void> authenticateWithPin(String pin) async {
    final currentState = state.value;
    if (currentState == null) {
      throw StateError('No user profile found');
    }

    state = const AsyncValue.loading();

    try {
      final userProfileDao = ref.read(userProfileDaoProvider);
      final dbProfile = await userProfileDao.getProfile();
      if (dbProfile == null) {
        throw StateError('No user profile found');
      }

      final profile = userProfileDao.toDomainModel(dbProfile);

      // Check lockout
      if (profile.isLockedOut) {
        throw AuthLockedOutException(profile.lockoutRemainingSeconds);
      }

      final pinService = ref.read(pinAuthServiceProvider);
      final result = await pinService.verifyPin(pin, profile);

      switch (result) {
        case PinVerifySuccess():
          // Update last auth time and reset attempts
          await userProfileDao.updateLastAuth(currentState.userId);
          await userProfileDao.resetFailedAttempts(currentState.userId);

          // Create new session
          final sessionService = ref.read(sessionServiceProvider);
          await sessionService.createSession();

          state = AsyncValue.data(currentState.copyWith(isAuthenticated: true));

        case PinVerifyIncorrect(:final attemptsRemaining):
          // Increment failed attempts
          final newCount =
              await userProfileDao.incrementFailedAttempts(currentState.userId);

          // Check if should lock out
          if (newCount >= UserProfile.maxFailedAttempts) {
            await userProfileDao.setLockout(
              currentState.userId,
              UserProfile.lockoutDuration,
            );
            state = AsyncValue.data(currentState);
            throw AuthLockedOutException(UserProfile.lockoutDuration.inSeconds);
          }

          state = AsyncValue.data(currentState);
          throw AuthFailedException(attemptsRemaining);

        case PinVerifyLockedOut(:final secondsRemaining):
          state = AsyncValue.data(currentState);
          throw AuthLockedOutException(secondsRemaining);

        case PinVerifyNotSetUp():
          state = AsyncValue.data(currentState);
          throw StateError('PIN not set up');

        case PinVerifyInvalidFormat():
          state = AsyncValue.data(currentState);
          throw const AuthFailedException(UserProfile.maxFailedAttempts);

        case PinVerifyError(:final message):
          state = AsyncValue.data(currentState);
          throw Exception(message);
      }
    } catch (e, st) {
      if (e is AuthLockedOutException || e is AuthFailedException) {
        rethrow;
      }
      state = AsyncValue.error(e, st);
      rethrow;
    }
  }

  /// Sign out - clear session but keep profile
  Future<void> signOut() async {
    final currentState = state.value;
    if (currentState == null) return;

    final sessionService = ref.read(sessionServiceProvider);
    await sessionService.clearSession();

    state = AsyncValue.data(currentState.copyWith(isAuthenticated: false));
  }

  /// Reset auth - clear all auth data (for "Forgot PIN")
  Future<void> resetAuth() async {
    final secureStorage = ref.read(secureStorageServiceProvider);
    await secureStorage.deleteAll();

    final sessionService = ref.read(sessionServiceProvider);
    await sessionService.clearSession();

    final userProfileDao = ref.read(userProfileDaoProvider);
    final dbProfile = await userProfileDao.getProfile();
    if (dbProfile != null) {
      await userProfileDao.deleteProfile(dbProfile.id);
    }

    state = const AsyncValue.data(null);
  }

  /// Check and refresh session if needed (call on app resume)
  Future<void> checkSession() async {
    final currentState = state.value;
    if (currentState == null || !currentState.isAuthenticated) return;

    final sessionService = ref.read(sessionServiceProvider);
    final status = await sessionService.getSessionStatus();

    if (status.requiresReauth) {
      state = AsyncValue.data(currentState.copyWith(isAuthenticated: false));
    } else {
      // Extend session if near expiry
      await sessionService.extendSessionIfNeeded();
    }
  }
}

/// Provider for available biometric types
final biometricAvailabilityProvider =
    FutureProvider<List<BiometricType>>((ref) async {
  final biometricService = ref.watch(biometricAuthServiceProvider);
  return biometricService.getAvailableBiometrics();
});

/// Provider for checking if device supports biometrics
final canUseBiometricsProvider = FutureProvider<bool>((ref) async {
  final biometricService = ref.watch(biometricAuthServiceProvider);
  final canCheck = await biometricService.canCheckBiometrics();
  final isSupported = await biometricService.isDeviceSupported();
  return canCheck && isSupported;
});

/// Provider for session status
final sessionStatusProvider = FutureProvider<SessionStatus>((ref) async {
  final sessionService = ref.watch(sessionServiceProvider);
  return sessionService.getSessionStatus();
});
