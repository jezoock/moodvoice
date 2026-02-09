import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/auth/data/biometric_auth_service.dart';
import 'package:moodvoice_flutter/features/auth/domain/use_cases/setup_biometric_auth.dart';
import 'package:moodvoice_flutter/features/auth/providers/auth_providers.dart';

/// Screen for setting up biometric authentication
/// AC #1: User can configure biometric authentication (Face ID/Touch ID/fingerprint)
/// AC #5: Auth flow meets WCAG 2.1 AA standards
/// AC #6: All touch targets are minimum 48x48dp
class BiometricSetupScreen extends ConsumerStatefulWidget {
  const BiometricSetupScreen({super.key});

  @override
  ConsumerState<BiometricSetupScreen> createState() =>
      _BiometricSetupScreenState();
}

class _BiometricSetupScreenState extends ConsumerState<BiometricSetupScreen> {
  bool _isLoading = false;
  String? _errorMessage;
  List<BiometricType> _availableBiometrics = [];

  @override
  void initState() {
    super.initState();
    _checkBiometrics();
  }

  Future<void> _checkBiometrics() async {
    final biometricService = ref.read(biometricAuthServiceProvider);
    final available = await biometricService.getAvailableBiometrics();

    if (mounted) {
      setState(() {
        _availableBiometrics = available;
      });
    }
  }

  String get _biometricTitle {
    if (_availableBiometrics.contains(BiometricType.faceId)) {
      return 'Face ID';
    } else if (_availableBiometrics.contains(BiometricType.fingerprint)) {
      return 'Fingerprint';
    } else if (_availableBiometrics.contains(BiometricType.iris)) {
      return 'Iris';
    }
    return 'Biometrics';
  }

  IconData get _biometricIcon {
    if (_availableBiometrics.contains(BiometricType.faceId)) {
      return Icons.face;
    } else if (_availableBiometrics.contains(BiometricType.iris)) {
      return Icons.remove_red_eye;
    }
    return Icons.fingerprint;
  }

  Future<void> _enableBiometrics() async {
    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authNotifier = ref.read(authStateProvider.notifier);
      await authNotifier.setupBiometric();

      if (mounted) {
        // Navigate to onboarding (placeholder - will be implemented in future stories)
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = _getErrorMessage(e);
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

  String _getErrorMessage(dynamic error) {
    if (error is BiometricAuthNotAvailable) {
      return 'Biometric authentication is not available on this device.';
    } else if (error is BiometricAuthNotEnrolled) {
      return 'No biometrics enrolled. Please set up biometrics in device settings.';
    } else if (error is BiometricAuthPasscodeNotSet) {
      return 'Please set up a device passcode first.';
    } else if (error is BiometricAuthLockedOut) {
      return 'Too many attempts. Please try again later.';
    }
    return 'Unable to set up biometrics. Please try again.';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.background,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        elevation: 0,
        leading: Semantics(
          button: true,
          label: 'Go back',
          child: IconButton(
            icon: const Icon(Icons.arrow_back, color: AppColors.textPrimary),
            onPressed: () => context.go('/auth/setup'),
          ),
        ),
      ),
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const Spacer(),

              // Biometric icon
              Center(
                child: Container(
                  width: 120,
                  height: 120,
                  decoration: BoxDecoration(
                    color: AppColors.primary.withOpacity(0.1),
                    shape: BoxShape.circle,
                  ),
                  child: Icon(
                    _biometricIcon,
                    color: AppColors.primary,
                    size: 64,
                    semanticLabel: '',
                  ),
                ),
              ),

              const SizedBox(height: 32),

              // Title
              Semantics(
                header: true,
                child: Text(
                  'Enable $_biometricTitle',
                  style: AppTypography.displaySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 16),

              // Description
              Text(
                'Use $_biometricTitle to quickly and securely access your MoodVoice data.',
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),

              if (_errorMessage != null) ...[
                const SizedBox(height: 24),
                Semantics(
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
                ),
              ],

              const Spacer(flex: 2),

              // Enable button
              Semantics(
                button: true,
                label: 'Enable $_biometricTitle authentication',
                child: ElevatedButton(
                  onPressed: _isLoading ? null : _enableBiometrics,
                  style: ElevatedButton.styleFrom(
                    backgroundColor: AppColors.primary,
                    foregroundColor: AppColors.textPrimary,
                    minimumSize:
                        const Size.fromHeight(56), // AC #6: 48dp minimum
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(12),
                    ),
                  ),
                  child: _isLoading
                      ? const SizedBox(
                          width: 24,
                          height: 24,
                          child: CircularProgressIndicator(
                            color: AppColors.textPrimary,
                            strokeWidth: 2,
                          ),
                        )
                      : Text(
                          'Enable $_biometricTitle',
                          style: AppTypography.labelLarge,
                        ),
                ),
              ),

              const SizedBox(height: 16),

              // Use PIN instead button
              Semantics(
                button: true,
                label: 'Use PIN instead',
                child: TextButton(
                  onPressed: () => context.go('/auth/setup/pin'),
                  style: TextButton.styleFrom(
                    minimumSize:
                        const Size.fromHeight(48), // AC #6: 48dp minimum
                  ),
                  child: Text(
                    'Use PIN instead',
                    style: AppTypography.labelLarge.copyWith(
                      color: AppColors.textSecondary,
                    ),
                  ),
                ),
              ),

              const SizedBox(height: 32),
            ],
          ),
        ),
      ),
    );
  }
}
