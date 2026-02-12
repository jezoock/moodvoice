/// Data class for emotion confirmation/correction result (Story 2.5, Task 7)
/// Passed from EmotionConfirmationCard to parent via onConfirmed callback.
class EmotionConfirmation {
  const EmotionConfirmation({
    required this.emotion,
    required this.wasCorrected,
    this.notes,
  });

  final String emotion;
  final bool wasCorrected;
  final String? notes;

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! EmotionConfirmation) return false;
    return emotion == other.emotion &&
        wasCorrected == other.wasCorrected &&
        notes == other.notes;
  }

  @override
  int get hashCode => Object.hash(emotion, wasCorrected, notes);

  @override
  String toString() =>
      'EmotionConfirmation(emotion: $emotion, wasCorrected: $wasCorrected, notes: $notes)';
}
