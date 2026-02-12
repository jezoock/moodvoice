import 'dart:convert';

/// Result of a voice check-in (Story 1.8, extended Stories 2.4, 2.5)
/// Per FR39: First check-in with guidance during onboarding
/// Per FR5: Users can confirm or correct detected emotion
/// Per architecture: check_in data model with readiness_score, emotion, processing_type
class CheckInResult {
  CheckInResult({
    required this.readinessScore,
    required this.emotionDetected,
    required this.processingType,
    required this.durationMs,
    required this.timestamp,
    required this.coachResponse,
    this.secondaryEmotions = const [],
    this.intensity = 'moderate',
    this.confidence = 0.7,
    this.confirmedEmotion,
    this.isConfirmed = false,
    this.wasCorrected = false,
    this.userNotes,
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
    List<String> secondaryEmotions = const [],
    String intensity = 'moderate',
    double confidence = 0.7,
  }) {
    return CheckInResult(
      readinessScore: readinessScore,
      emotionDetected: emotionDetected,
      processingType: processingType,
      durationMs: durationMs,
      timestamp: DateTime.now().toUtc(),
      coachResponse: coachResponse,
      secondaryEmotions: secondaryEmotions,
      intensity: intensity,
      confidence: confidence,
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
      secondaryEmotions: (json['secondaryEmotions'] as List<dynamic>?)
              ?.cast<String>() ??
          const [],
      intensity: json['intensity'] as String? ?? 'moderate',
      confidence: (json['confidence'] as num?)?.toDouble() ?? 0.7,
      confirmedEmotion: json['confirmedEmotion'] as String?,
      isConfirmed: json['isConfirmed'] as bool? ?? false,
      wasCorrected: json['wasCorrected'] as bool? ?? false,
      userNotes: json['userNotes'] as String?,
    );
  }
  final int readinessScore;
  final String emotionDetected;
  final String processingType;
  final int durationMs;
  final DateTime timestamp;
  final String coachResponse;
  final List<String> secondaryEmotions;
  final String intensity;
  final double confidence;

  /// Story 2.5: User-confirmed or corrected emotion (null if skipped)
  final String? confirmedEmotion;

  /// Story 2.5: Whether the user explicitly confirmed the detection
  final bool isConfirmed;

  /// Story 2.5: Whether the user changed the detected emotion
  final bool wasCorrected;

  /// Story 2.5: Optional text note from user (max 200 chars)
  final String? userNotes;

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

  /// Encode secondaryEmotions as JSON string for database storage
  String get secondaryEmotionsJson => jsonEncode(secondaryEmotions);

  /// Story 2.5: Apply user confirmation or correction to this result.
  /// Returns a new CheckInResult with confirmation fields populated.
  CheckInResult applyConfirmation({
    required String emotion,
    String? notes,
  }) {
    final trimmedNotes =
        notes != null && notes.isNotEmpty ? notes : null;
    return copyWith(
      confirmedEmotion: emotion,
      isConfirmed: true,
      wasCorrected: emotion != emotionDetected,
      userNotes: trimmedNotes,
    );
  }

  CheckInResult copyWith({
    int? readinessScore,
    String? emotionDetected,
    String? processingType,
    int? durationMs,
    DateTime? timestamp,
    String? coachResponse,
    List<String>? secondaryEmotions,
    String? intensity,
    double? confidence,
    String? confirmedEmotion,
    bool? isConfirmed,
    bool? wasCorrected,
    String? userNotes,
  }) {
    return CheckInResult(
      readinessScore: readinessScore ?? this.readinessScore,
      emotionDetected: emotionDetected ?? this.emotionDetected,
      processingType: processingType ?? this.processingType,
      durationMs: durationMs ?? this.durationMs,
      timestamp: timestamp ?? this.timestamp,
      coachResponse: coachResponse ?? this.coachResponse,
      secondaryEmotions: secondaryEmotions ?? this.secondaryEmotions,
      intensity: intensity ?? this.intensity,
      confidence: confidence ?? this.confidence,
      confirmedEmotion: confirmedEmotion ?? this.confirmedEmotion,
      isConfirmed: isConfirmed ?? this.isConfirmed,
      wasCorrected: wasCorrected ?? this.wasCorrected,
      userNotes: userNotes ?? this.userNotes,
    );
  }

  Map<String, dynamic> toJson() {
    final json = <String, dynamic>{
      'readinessScore': readinessScore,
      'emotionDetected': emotionDetected,
      'processingType': processingType,
      'durationMs': durationMs,
      'timestamp': timestamp.toIso8601String(),
      'coachResponse': coachResponse,
      'secondaryEmotions': secondaryEmotions,
      'intensity': intensity,
      'confidence': confidence,
      'isConfirmed': isConfirmed,
      'wasCorrected': wasCorrected,
    };
    if (confirmedEmotion != null) {
      json['confirmedEmotion'] = confirmedEmotion;
    }
    if (userNotes != null) {
      json['userNotes'] = userNotes;
    }
    return json;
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
        coachResponse == other.coachResponse &&
        _listsEqual(secondaryEmotions, other.secondaryEmotions) &&
        intensity == other.intensity &&
        confidence == other.confidence &&
        confirmedEmotion == other.confirmedEmotion &&
        isConfirmed == other.isConfirmed &&
        wasCorrected == other.wasCorrected &&
        userNotes == other.userNotes;
  }

  @override
  int get hashCode => Object.hash(
        readinessScore,
        emotionDetected,
        processingType,
        durationMs,
        timestamp,
        coachResponse,
        Object.hashAll(secondaryEmotions),
        intensity,
        confidence,
        confirmedEmotion,
        isConfirmed,
        wasCorrected,
        userNotes,
      );

  @override
  String toString() => 'CheckInResult('
      'readinessScore: $readinessScore, '
      'emotionDetected: $emotionDetected, '
      'processingType: $processingType, '
      'intensity: $intensity, '
      'durationMs: $durationMs)';

  static bool _listsEqual(List<String> a, List<String> b) {
    if (a.length != b.length) return false;
    for (var i = 0; i < a.length; i++) {
      if (a[i] != b[i]) return false;
    }
    return true;
  }
}
