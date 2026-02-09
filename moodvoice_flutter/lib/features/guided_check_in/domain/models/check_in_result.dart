/// Result of a voice check-in (Story 1.8)
/// Per FR39: First check-in with guidance during onboarding
/// Per architecture: check_in data model with readiness_score, emotion, processing_type
class CheckInResult {
  CheckInResult({
    required this.readinessScore,
    required this.emotionDetected,
    required this.processingType,
    required this.durationMs,
    required this.timestamp,
    required this.coachResponse,
  }) {
    if (readinessScore < 1 || readinessScore > 10) {
      throw ArgumentError(
        'readinessScore must be between 1 and 10, got $readinessScore',
      );
    }
  }

  /// Create a result with the current UTC timestamp
  factory CheckInResult.now({
    required int readinessScore,
    required String emotionDetected,
    required String processingType,
    required int durationMs,
    required String coachResponse,
  }) {
    return CheckInResult(
      readinessScore: readinessScore,
      emotionDetected: emotionDetected,
      processingType: processingType,
      durationMs: durationMs,
      timestamp: DateTime.now().toUtc(),
      coachResponse: coachResponse,
    );
  }

  factory CheckInResult.fromJson(Map<String, dynamic> json) {
    return CheckInResult(
      readinessScore: json['readinessScore'] as int,
      emotionDetected: json['emotionDetected'] as String,
      processingType: json['processingType'] as String,
      durationMs: json['durationMs'] as int,
      timestamp: DateTime.parse(json['timestamp'] as String),
      coachResponse: json['coachResponse'] as String,
    );
  }
  final int readinessScore;
  final String emotionDetected;
  final String processingType;
  final int durationMs;
  final DateTime timestamp;
  final String coachResponse;

  /// Tone level based on readiness score
  /// Standard (6-10), Neutral (3-5), Clinical (1-2)
  String get toneLevel {
    if (readinessScore >= 6) return 'standard';
    if (readinessScore >= 3) return 'neutral';
    return 'clinical';
  }

  /// Human-readable label for the readiness score
  String get scoreLabel {
    return switch (readinessScore) {
      10 => 'Thriving',
      9 => 'Energized',
      8 => 'Feeling Good',
      7 => 'Steady',
      6 => 'Okay',
      5 => 'Mixed',
      4 => 'Low Energy',
      3 => 'Struggling',
      2 => 'Tough Day',
      1 => 'Need Support',
      _ => 'Unknown',
    };
  }

  /// Formatted recording duration
  String get formattedDuration {
    final totalSeconds = durationMs ~/ 1000;
    final minutes = totalSeconds ~/ 60;
    final seconds = totalSeconds % 60;
    if (minutes > 0) {
      return '${minutes}m ${seconds}s';
    }
    return '${seconds}s';
  }

  CheckInResult copyWith({
    int? readinessScore,
    String? emotionDetected,
    String? processingType,
    int? durationMs,
    DateTime? timestamp,
    String? coachResponse,
  }) {
    return CheckInResult(
      readinessScore: readinessScore ?? this.readinessScore,
      emotionDetected: emotionDetected ?? this.emotionDetected,
      processingType: processingType ?? this.processingType,
      durationMs: durationMs ?? this.durationMs,
      timestamp: timestamp ?? this.timestamp,
      coachResponse: coachResponse ?? this.coachResponse,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'readinessScore': readinessScore,
      'emotionDetected': emotionDetected,
      'processingType': processingType,
      'durationMs': durationMs,
      'timestamp': timestamp.toIso8601String(),
      'coachResponse': coachResponse,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CheckInResult) return false;
    return readinessScore == other.readinessScore &&
        emotionDetected == other.emotionDetected &&
        processingType == other.processingType &&
        durationMs == other.durationMs &&
        timestamp == other.timestamp &&
        coachResponse == other.coachResponse;
  }

  @override
  int get hashCode => Object.hash(
        readinessScore,
        emotionDetected,
        processingType,
        durationMs,
        timestamp,
        coachResponse,
      );

  @override
  String toString() => 'CheckInResult('
      'readinessScore: $readinessScore, '
      'emotionDetected: $emotionDetected, '
      'processingType: $processingType, '
      'durationMs: $durationMs)';
}
