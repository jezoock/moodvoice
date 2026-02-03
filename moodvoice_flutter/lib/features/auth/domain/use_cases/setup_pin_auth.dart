import 'package:moodvoice_flutter/features/auth/domain/models/user_profile.dart';

/// Result of PIN setup attempt
sealed class SetupPinResult {
  const SetupPinResult();
}

class SetupPinSuccess extends SetupPinResult {
  final UserProfile profile;
  const SetupPinSuccess(this.profile);
}

class SetupPinMismatch extends SetupPinResult {
  const SetupPinMismatch();
}

class SetupPinTooShort extends SetupPinResult {
  const SetupPinTooShort();
}

class SetupPinFailure extends SetupPinResult {
  final String message;
  const SetupPinFailure(this.message);
}

/// Use case for setting up PIN authentication
/// AC #2: User can set up a 6-digit PIN
abstract interface class SetupPinAuth {
  /// Validate PIN format (6 digits)
  bool isValidPin(String pin);

  /// Setup PIN authentication for the user
  /// [pin] - The 6-digit PIN to set
  /// [confirmPin] - Confirmation PIN (must match)
  Future<SetupPinResult> execute({
    required String pin,
    required String confirmPin,
  });
}

/// PIN validation constants
abstract final class PinConstants {
  static const int pinLength = 6;
  static final RegExp pinPattern = RegExp(r'^\d{6}$');
}
