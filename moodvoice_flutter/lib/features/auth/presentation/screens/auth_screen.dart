import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/auth/data/biometric_auth_service.dart';
import 'package:moodvoice_flutter/features/auth/domain/models/auth_method.dart';
import 'package:moodvoice_flutter/features/auth/presentation/widgets/pin_input_widget.dart';
import 'package:moodvoice_flutter/features/auth/providers/auth_providers.dart';

/// Screen for returning users to authenticate
/// AC #7: Returning user can use their previously configured method
/// AC #5: Auth flow meets WCAG 2.1 AA standards
/// AC #6: All touch targets are minimum 48x48dp
class AuthScreen extends ConsumerStatefulWidget {
  const AuthScreen({super.key});

  @override
  ConsumerState<AuthScreen> createState() => _AuthScreenState();
}

class _AuthScreenState extends ConsumerState<AuthScreen> {
  String? _errorMessage;
  bool _isLoading = false;
  int? _lockoutSecondsRemaining;

  @override
  void initState() {
    super.initState();
    _attemptBiometricAuth();
  }

  Future<void> _attemptBiometricAuth() async {
    final authState = ref.read(authStateProvider);
    final authMethod = authState.value?.authMethod;

    if (authMethod == AuthMethod.biometric) {
      setState(() {
        _isLoading = true;
        _errorMessage = null;
      });

      try {
        final authNotifier = ref.read(authStateProvider.notifier);
        await authNotifier.authenticate();

        if (mounted) {
          context.go('/');
        }
      } catch (e) {
        if (mounted) {
          setState(() {
            _errorMessage = _getBiometricErrorMessage(e);
          });
        }
      } finally {
        if (mounted) {
          setState(() {
            _isLoading = false;
          });
        }
      }
    }
  }

  String _getBiometricErrorMessage(dynamic error) {
    if (error is BiometricAuthNotAvailable) {
      return 'Biometric authentication is not available.';
    } else if (error is BiometricAuthLockedOut) {
      return 'Too many attempts. Please try again later.';
    }
    return 'Authentication failed. Please try again.';
  }

  Future<void> _onPinComplete(String pin) async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authNotifier = ref.read(authStateProvider.notifier);
      await authNotifier.authenticateWithPin(pin);

      if (mounted) {
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        if (e is AuthLockedOutException) {
          setState(() {
            _lockoutSecondsRemaining = e.secondsRemaining;
            _errorMessage = null;
          });
          _startLockoutTimer();
        } else if (e is AuthFailedException) {
          setState(() {
            _errorMessage = 'Incorrect PIN. ${e.attemptsRemaining} attempts remaining.';
          });
        } else {
          setState(() {
            _errorMessage = 'Authentication failed. Please try again.';
          });
        }
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
  }

  void _startLockoutTimer() {
    Future.delayed(const Duration(seconds: 1), () {
      if (mounted && _lockoutSecondsRemaining != null) {
        setState(() {
          _lockoutSecondsRemaining = _lockoutSecondsRemaining! - 1;
          if (_lockoutSecondsRemaining! <= 0) {
            _lockoutSecondsRemaining = null;
          }
        });
        if (_lockoutSecondsRemaining != null) {
          _startLockoutTimer();
        }
      }
    });
  }

  @override
  Widget build(BuildContext context) {
    final authState = ref.watch(authStateProvider);
    final authMethod = authState.value?.authMethod ?? AuthMethod.pin;
    final isBiometric = authMethod == AuthMethod.biometric;

    return Scaffold(
      backgroundColor: AppColors.background,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 64),

              // Welcome back text
              Semantics(
                header: true,
                child: Text(
                  'Welcome Back',
                  style: AppTypography.displaySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 8),

              Text(
                isBiometric
                    ? 'Authenticate to continue'
                    : 'Enter your PIN to continue',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 48),

              // Lockout display
              if (_lockoutSecondsRemaining != null) ...[
                Semantics(
                  liveRegion: true,
                  child: Container(
                    padding: const EdgeInsets.all(24),
                    decoration: BoxDecoration(
                      color: AppColors.error.withOpacity(0.1),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Column(
                      children: [
                        const Icon(
                          Icons.lock_clock,
                          color: AppColors.error,
                          size: 48,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          'Too many failed attempts',
                          style: AppTypography.titleMedium.copyWith(
                            color: AppColors.error,
                          ),
                        ),
                        const SizedBox(height: 8),
                        Text(
                          'Please wait $_lockoutSecondsRemaining seconds',
                          style: AppTypography.bodyLarge.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ] else if (isBiometric) ...[
                // Biometric auth UI
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                else ...[
                  Center(
                    child: Container(
                      width: 120,
                      height: 120,
                      decoration: BoxDecoration(
                        color: AppColors.primary.withOpacity(0.1),
                        shape: BoxShape.circle,
                      ),
                      child: const Icon(
                        Icons.fingerprint,
                        color: AppColors.primary,
                        size: 64,
                        semanticLabel: '',
                      ),
                    ),
                  ),

                  if (_errorMessage != null) ...[
                    const SizedBox(height: 24),
                    _buildErrorMessage(),
                  ],

                  const SizedBox(height: 32),

                  Semantics(
                    button: true,
                    label: 'Authenticate with biometrics',
                    child: ElevatedButton(
                      onPressed: _attemptBiometricAuth,
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppColors.primary,
                        foregroundColor: AppColors.textPrimary,
                        minimumSize: const Size.fromHeight(56),
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(12),
                        ),
                      ),
                      child: Text(
                        'Try Again',
                        style: AppTypography.labelLarge,
                      ),
                    ),
                  ),
                ],
              ] else ...[
                // PIN auth UI
                if (_isLoading)
                  const Center(
                    child: CircularProgressIndicator(
                      color: AppColors.primary,
                    ),
                  )
                else
                  PinInputWidget(
                    onPinComplete: _onPinComplete,
                    errorMessage: _errorMessage,
                    semanticLabel: 'Enter your 6-digit PIN',
                  ),
              ],

              const SizedBox(height: 32),

              // Forgot PIN link
              if (!isBiometric && _lockoutSecondsRemaining == null) ...[
                Semantics(
                  button: true,
                  label: 'Forgot PIN? This will reset your data.',
                  child: TextButton(
                    onPressed: () => _showForgotPinDialog(),
                    style: TextButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                    child: Text(
                      'Forgot PIN?',
                      style: AppTypography.labelLarge.copyWith(
                        color: AppColors.textSecondary,
                      ),
                    ),
                  ),
                ),
              ],

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Semantics(
      liveRegion: true,
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: AppColors.error.withOpacity(0.1),
          borderRadius: BorderRadius.circular(12),
        ),
        child: Row(
          children: [
            const Icon(
              Icons.error_outline,
              color: AppColors.error,
              size: 24,
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                _errorMessage!,
                style: AppTypography.bodyMedium.copyWith(
                  color: AppColors.error,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showForgotPinDialog() {
    showDialog<void>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppColors.surfaceElevated,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(16),
        ),
        title: Text(
          'Reset PIN?',
          style: AppTypography.titleLarge.copyWith(
            color: AppColors.textPrimary,
          ),
        ),
        content: Text(
          'This will delete all your local data and you\'ll need to set up MoodVoice again.',
          style: AppTypography.bodyMedium.copyWith(
            color: AppColors.textSecondary,
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(
              'Cancel',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.textSecondary,
              ),
            ),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(context);
              final authNotifier = ref.read(authStateProvider.notifier);
              await authNotifier.resetAuth();
              if (mounted) {
                context.go('/auth/setup');
              }
            },
            child: Text(
              'Reset',
              style: AppTypography.labelLarge.copyWith(
                color: AppColors.error,
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Exception for locked out authentication attempts
class AuthLockedOutException implements Exception {
  final int secondsRemaining;
  const AuthLockedOutException(this.secondsRemaining);
}

/// Exception for failed authentication with remaining attempts
class AuthFailedException implements Exception {
  final int attemptsRemaining;
  const AuthFailedException(this.attemptsRemaining);
}
