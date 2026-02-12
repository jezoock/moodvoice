import 'package:flutter_test/flutter_test.dart';
import 'package:moodvoice_flutter/features/check_in/domain/models/check_in_session.dart';

void main() {
  group('CheckInSessionStatus', () {
    test('has all expected values', () {
      expect(CheckInSessionStatus.values, hasLength(6));
      expect(CheckInSessionStatus.values, contains(CheckInSessionStatus.idle));
      expect(
        CheckInSessionStatus.values,
        contains(CheckInSessionStatus.recording),
      );
      expect(
        CheckInSessionStatus.values,
        contains(CheckInSessionStatus.stopped),
      );
      expect(
        CheckInSessionStatus.values,
        contains(CheckInSessionStatus.processing),
      );
      expect(
        CheckInSessionStatus.values,
        contains(CheckInSessionStatus.completed),
      );
      expect(
        CheckInSessionStatus.values,
        contains(CheckInSessionStatus.cancelled),
      );
    });
  });

  group('CheckInSession', () {
    late CheckInSession session;

    setUp(() {
      session = CheckInSession(
        id: 'test-uuid-123',
        startedAt: DateTime.utc(2026, 2, 9, 10),
      );
    });

    test('creates with default values', () {
      expect(session.id, 'test-uuid-123');
      expect(session.audioPath, isNull);
      expect(session.startedAt, DateTime.utc(2026, 2, 9, 10));
      expect(session.stoppedAt, isNull);
      expect(session.durationMs, 0);
      expect(session.status, CheckInSessionStatus.idle);
    });

    test('creates with all fields', () {
      final fullSession = CheckInSession(
        id: 'uuid-456',
        audioPath: '/tmp/recording.m4a',
        startedAt: DateTime.utc(2026, 2, 9, 10),
        stoppedAt: DateTime.utc(2026, 2, 9, 10, 1),
        durationMs: 60000,
        status: CheckInSessionStatus.completed,
      );

      expect(fullSession.audioPath, '/tmp/recording.m4a');
      expect(fullSession.stoppedAt, DateTime.utc(2026, 2, 9, 10, 1));
      expect(fullSession.durationMs, 60000);
      expect(fullSession.status, CheckInSessionStatus.completed);
    });

    test('copyWith updates specified fields', () {
      final updated = session.copyWith(
        audioPath: '/tmp/test.m4a',
        status: CheckInSessionStatus.recording,
        durationMs: 5000,
      );

      expect(updated.id, 'test-uuid-123');
      expect(updated.audioPath, '/tmp/test.m4a');
      expect(updated.status, CheckInSessionStatus.recording);
      expect(updated.durationMs, 5000);
      expect(updated.startedAt, session.startedAt);
    });

    test('copyWith preserves unchanged fields', () {
      final updated = session.copyWith(durationMs: 3000);

      expect(updated.id, session.id);
      expect(updated.audioPath, session.audioPath);
      expect(updated.startedAt, session.startedAt);
      expect(updated.stoppedAt, session.stoppedAt);
      expect(updated.status, session.status);
    });

    test('toJson serializes correctly', () {
      final json = session.toJson();

      expect(json['id'], 'test-uuid-123');
      expect(json['audioPath'], isNull);
      expect(json['startedAt'], '2026-02-09T10:00:00.000Z');
      expect(json['stoppedAt'], isNull);
      expect(json['durationMs'], 0);
      expect(json['status'], 'idle');
    });

    test('fromJson deserializes correctly', () {
      final json = {
        'id': 'uuid-789',
        'audioPath': '/tmp/file.m4a',
        'startedAt': '2026-02-09T10:00:00.000Z',
        'stoppedAt': '2026-02-09T10:01:00.000Z',
        'durationMs': 60000,
        'status': 'completed',
      };

      final deserialized = CheckInSession.fromJson(json);

      expect(deserialized.id, 'uuid-789');
      expect(deserialized.audioPath, '/tmp/file.m4a');
      expect(deserialized.durationMs, 60000);
      expect(deserialized.status, CheckInSessionStatus.completed);
    });

    test('fromJson handles null optional fields', () {
      final json = {
        'id': 'uuid-abc',
        'audioPath': null,
        'startedAt': '2026-02-09T10:00:00.000Z',
        'stoppedAt': null,
        'durationMs': 0,
        'status': 'idle',
      };

      final deserialized = CheckInSession.fromJson(json);

      expect(deserialized.audioPath, isNull);
      expect(deserialized.stoppedAt, isNull);
    });

    test('equality works correctly', () {
      final other = CheckInSession(
        id: 'test-uuid-123',
        startedAt: DateTime.utc(2026, 2, 9, 10),
      );

      expect(session, equals(other));
      expect(session.hashCode, equals(other.hashCode));
    });

    test('inequality with different id', () {
      final other = CheckInSession(
        id: 'different-uuid',
        startedAt: DateTime.utc(2026, 2, 9, 10),
      );

      expect(session, isNot(equals(other)));
    });

    test('toString provides readable output', () {
      final str = session.toString();

      expect(str, contains('CheckInSession'));
      expect(str, contains('test-uuid-123'));
      expect(str, contains('idle'));
    });
  });
}
