import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:moodvoice_flutter/core/theme/app_colors.dart';

/// Widget for 6-digit PIN entry
/// AC #2: User can set up a 6-digit PIN
/// AC #6: All touch targets are minimum 48x48dp
class PinInputWidget extends StatefulWidget {
  /// Callback when PIN is complete (6 digits entered)
  final ValueChanged<String> onPinComplete;

  /// Callback when PIN changes (for validation display)
  final ValueChanged<String>? onPinChanged;

  /// Error message to display (e.g., "Incorrect PIN")
  final String? errorMessage;

  /// Whether to show the PIN digits (for accessibility) vs dots
  final bool obscureText;

  /// Label for the PIN input (for accessibility)
  final String semanticLabel;

  const PinInputWidget({
    super.key,
    required this.onPinComplete,
    this.onPinChanged,
    this.errorMessage,
    this.obscureText = true,
    this.semanticLabel = 'Enter your 6-digit PIN',
  });

  @override
  State<PinInputWidget> createState() => PinInputWidgetState();
}

class PinInputWidgetState extends State<PinInputWidget> {
  String _pin = '';

  static const int _pinLength = 6;

  void _addDigit(String digit) {
    if (_pin.length < _pinLength) {
      // Haptic feedback
      HapticFeedback.lightImpact();

      setState(() {
        _pin += digit;
      });

      widget.onPinChanged?.call(_pin);

      if (_pin.length == _pinLength) {
        widget.onPinComplete(_pin);
      }
    }
  }

  void _removeDigit() {
    if (_pin.isNotEmpty) {
      HapticFeedback.lightImpact();

      setState(() {
        _pin = _pin.substring(0, _pin.length - 1);
      });

      widget.onPinChanged?.call(_pin);
    }
  }

  void _clearAll() {
    if (_pin.isNotEmpty) {
      HapticFeedback.mediumImpact();

      setState(() {
        _pin = '';
      });

      widget.onPinChanged?.call(_pin);
    }
  }

  /// Reset the PIN input (call from parent via GlobalKey)
  void reset() {
    setState(() {
      _pin = '';
    });
  }

  @override
  Widget build(BuildContext context) {
    return Semantics(
      label: widget.semanticLabel,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          // PIN display (dots or digits)
          _buildPinDisplay(),

          if (widget.errorMessage != null) ...[
            const SizedBox(height: 16),
            _buildErrorMessage(),
          ],

          const SizedBox(height: 32),

          // Number pad
          _buildNumberPad(),
        ],
      ),
    );
  }

  Widget _buildPinDisplay() {
    return Semantics(
      label:
          '${_pin.length} of $_pinLength digits entered${_pin.isEmpty ? '' : widget.obscureText ? '' : ', current PIN: $_pin'}',
      excludeSemantics: true,
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        children: List.generate(_pinLength, (index) {
          final isFilled = index < _pin.length;
          return Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: AnimatedContainer(
              duration: const Duration(milliseconds: 150),
              width: 16,
              height: 16,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: isFilled
                    ? AppColors.primary
                    : AppColors.surfaceElevated,
                border: Border.all(
                  color: isFilled
                      ? AppColors.primary
                      : AppColors.textSecondary,
                  width: 2,
                ),
              ),
              child: widget.obscureText || !isFilled
                  ? null
                  : Center(
                      child: Text(
                        _pin[index],
                        style: const TextStyle(
                          color: AppColors.textPrimary,
                          fontSize: 12,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ),
            ),
          );
        }),
      ),
    );
  }

  Widget _buildErrorMessage() {
    return Semantics(
      liveRegion: true,
      child: Text(
        widget.errorMessage!,
        style: const TextStyle(
          color: AppColors.error,
          fontSize: 14,
        ),
        textAlign: TextAlign.center,
      ),
    );
  }

  Widget _buildNumberPad() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        // Rows 1-2-3, 4-5-6, 7-8-9
        for (var row = 0; row < 3; row++)
          Padding(
            padding: const EdgeInsets.only(bottom: 16),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var col = 0; col < 3; col++)
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 16),
                    child: _buildDigitButton('${row * 3 + col + 1}'),
                  ),
              ],
            ),
          ),

        // Bottom row: Clear, 0, Backspace
        Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildActionButton(
                icon: Icons.clear_all,
                label: 'Clear all digits',
                onTap: _clearAll,
              ),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildDigitButton('0'),
            ),
            Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16),
              child: _buildActionButton(
                icon: Icons.backspace_outlined,
                label: 'Delete last digit',
                onTap: _removeDigit,
              ),
            ),
          ],
        ),
      ],
    );
  }

  Widget _buildDigitButton(String digit) {
    return Semantics(
      button: true,
      label: 'Digit $digit',
      child: InkWell(
        onTap: () => _addDigit(digit),
        borderRadius: BorderRadius.circular(40),
        child: Container(
          // AC #6: 48x48dp minimum touch target
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceElevated,
            boxShadow: [
              // Neuromorphic shadow - dark bottom-right
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                offset: const Offset(4, 4),
                blurRadius: 8,
              ),
              // Neuromorphic shadow - light top-left
              BoxShadow(
                color: Colors.white.withOpacity(0.05),
                offset: const Offset(-4, -4),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: Text(
              digit,
              style: const TextStyle(
                color: AppColors.textPrimary,
                fontSize: 28,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildActionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    return Semantics(
      button: true,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(40),
        child: Container(
          // AC #6: 48x48dp minimum touch target
          width: 80,
          height: 80,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            color: AppColors.surfaceElevated,
            boxShadow: [
              BoxShadow(
                color: Colors.black.withOpacity(0.3),
                offset: const Offset(4, 4),
                blurRadius: 8,
              ),
              BoxShadow(
                color: Colors.white.withOpacity(0.05),
                offset: const Offset(-4, -4),
                blurRadius: 8,
              ),
            ],
          ),
          child: Center(
            child: Icon(
              icon,
              color: AppColors.textSecondary,
              size: 24,
            ),
          ),
        ),
      ),
    );
  }
}
