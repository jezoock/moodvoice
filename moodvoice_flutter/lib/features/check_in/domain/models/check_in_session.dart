/// Status of a voice check-in session
enum CheckInSessionStatus {
  idle,
  recording,
  stopped,
  processing,
  completed,
  cancelled,
}

/// Represents a single voice check-in session (Story 2.1)
/// Tracks the lifecycle of a check-in from initiation to completion
class CheckInSession {
  CheckInSession({
    required this.id,
    required this.startedAt,
    this.audioPath,
    this.stoppedAt,
    this.durationMs = 0,
    this.status = CheckInSessionStatus.idle,
  });

  factory CheckInSession.fromJson(Map<String, dynamic> json) {
    return CheckInSession(
      id: json['id'] as String,
      audioPath: json['audioPath'] as String?,
      startedAt: DateTime.parse(json['startedAt'] as String),
      stoppedAt: json['stoppedAt'] != null
          ? DateTime.parse(json['stoppedAt'] as String)
          : null,
      durationMs: json['durationMs'] as int,
      status: CheckInSessionStatus.values.firstWhere(
        (s) => s.name == json['status'] as String,
      ),
    );
  }

  final String id;
  final String? audioPath;
  final DateTime startedAt;
  final DateTime? stoppedAt;
  final int durationMs;
  final CheckInSessionStatus status;

  CheckInSession copyWith({
    String? id,
    String? audioPath,
    DateTime? startedAt,
    DateTime? stoppedAt,
    int? durationMs,
    CheckInSessionStatus? status,
  }) {
    return CheckInSession(
      id: id ?? this.id,
      audioPath: audioPath ?? this.audioPath,
      startedAt: startedAt ?? this.startedAt,
      stoppedAt: stoppedAt ?? this.stoppedAt,
      durationMs: durationMs ?? this.durationMs,
      status: status ?? this.status,
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'audioPath': audioPath,
      'startedAt': startedAt.toIso8601String(),
      'stoppedAt': stoppedAt?.toIso8601String(),
      'durationMs': durationMs,
      'status': status.name,
    };
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    if (other is! CheckInSession) return false;
    return id == other.id &&
        audioPath == other.audioPath &&
        startedAt == other.startedAt &&
        stoppedAt == other.stoppedAt &&
        durationMs == other.durationMs &&
        status == other.status;
  }

  @override
  int get hashCode => Object.hash(
        id,
        audioPath,
        startedAt,
        stoppedAt,
        durationMs,
        status,
      );

  @override
  String toString() => 'CheckInSession('
      'id: $id, '
      'status: ${status.name}, '
      'durationMs: $durationMs)';
}
