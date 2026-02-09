import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';
import 'package:moodvoice_flutter/core/theme/app_typography.dart';
import 'package:moodvoice_flutter/features/auth/presentation/widgets/pin_input_widget.dart';
import 'package:moodvoice_flutter/features/auth/providers/auth_providers.dart';

/// Screen for setting up PIN authentication
/// AC #2: User can alternatively set up a 6-digit PIN
/// AC #5: Auth flow meets WCAG 2.1 AA standards
/// AC #6: All touch targets are minimum 48x48dp
class PinSetupScreen extends ConsumerStatefulWidget {
  const PinSetupScreen({super.key});

  @override
  ConsumerState<PinSetupScreen> createState() => _PinSetupScreenState();
}

class _PinSetupScreenState extends ConsumerState<PinSetupScreen> {
  _PinSetupStep _step = _PinSetupStep.create;
  String _firstPin = '';
  String? _errorMessage;
  bool _isLoading = false;

  final GlobalKey<PinInputWidgetState> _pinInputKey = GlobalKey();

  String get _title {
    return switch (_step) {
      _PinSetupStep.create => 'Create a 6-digit PIN',
      _PinSetupStep.confirm => 'Confirm your PIN',
    };
  }

  String get _subtitle {
    return switch (_step) {
      _PinSetupStep.create => "You'll use this PIN to unlock MoodVoice",
      _PinSetupStep.confirm => 'Enter your PIN again to confirm',
    };
  }

  void _onPinComplete(String pin) {
    if (_step == _PinSetupStep.create) {
      setState(() {
        _firstPin = pin;
        _step = _PinSetupStep.confirm;
        _errorMessage = null;
      });
      // Reset the PIN input for confirmation
      _pinInputKey.currentState?.reset();
    } else {
      _confirmPin(pin);
    }
  }

  Future<void> _confirmPin(String confirmPin) async {
    if (confirmPin != _firstPin) {
      setState(() {
        _errorMessage = "PINs don't match. Please try again.";
        _step = _PinSetupStep.create;
        _firstPin = '';
      });
      _pinInputKey.currentState?.reset();
      return;
    }

    setState(() {
      _isLoading = true;
      _errorMessage = null;
    });

    try {
      final authNotifier = ref.read(authStateProvider.notifier);
      await authNotifier.setupPin(confirmPin);

      if (mounted) {
        // Navigate to onboarding (placeholder - will be implemented in future stories)
        context.go('/');
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _errorMessage = 'Unable to set up PIN. Please try again.';
          _step = _PinSetupStep.create;
          _firstPin = '';
        });
        _pinInputKey.currentState?.reset();
      }
    } finally {
      if (mounted) {
        setState(() {
          _isLoading = false;
        });
      }
    }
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
            onPressed: () {
              if (_step == _PinSetupStep.confirm) {
                setState(() {
                  _step = _PinSetupStep.create;
                  _firstPin = '';
                  _errorMessage = null;
                });
                _pinInputKey.currentState?.reset();
              } else {
                context.go('/auth/setup');
              }
            },
          ),
        ),
      ),
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              const SizedBox(height: 32),

              // Title
              Semantics(
                header: true,
                child: Text(
                  _title,
                  style: AppTypography.displaySmall.copyWith(
                    color: AppColors.textPrimary,
                  ),
                  textAlign: TextAlign.center,
                ),
              ),

              const SizedBox(height: 8),

              // Subtitle
              Text(
                _subtitle,
                style: AppTypography.bodyLarge.copyWith(
                  color: AppColors.textSecondary,
                ),
                textAlign: TextAlign.center,
              ),

              const SizedBox(height: 48),

              // PIN input
              if (_isLoading)
                const Center(
                  child: CircularProgressIndicator(
                    color: AppColors.primary,
                  ),
                )
              else
                PinInputWidget(
                  key: _pinInputKey,
                  onPinComplete: _onPinComplete,
                  errorMessage: _errorMessage,
                  semanticLabel: _step == _PinSetupStep.create
                      ? 'Create your 6-digit PIN'
                      : 'Confirm your 6-digit PIN',
                ),

              const SizedBox(height: 48),

              // Security note
              Semantics(
                label: 'Security note',
                child: Container(
                  padding: const EdgeInsets.all(16),
                  decoration: BoxDecoration(
                    color: AppColors.surfaceElevated,
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Row(
                    children: [
                      const Icon(
                        Icons.security,
                        color: AppColors.primary,
                        size: 24,
                        semanticLabel: '',
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: Text(
                          'Your PIN is securely hashed and never stored as plaintext.',
                          style: AppTypography.bodySmall.copyWith(
                            color: AppColors.textSecondary,
                          ),
                        ),
                      ),
                    ],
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

enum _PinSetupStep {
  create,
  confirm,
}
