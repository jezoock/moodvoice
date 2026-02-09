import 'dart:async';
import 'dart:io';

import 'package:path_provider/path_provider.dart';
import 'package:record/record.dart';

/// Service wrapping audio recording for voice check-in (Story 1.8, Task 2)
/// Uses the `record` package (AudioRecorder) for microphone access
/// Per architecture: record package with foreground-only voice processing
class VoiceCaptureService {
  VoiceCaptureService({AudioRecorder? recorder})
      : _recorder = recorder ?? AudioRecorder();

  final AudioRecorder _recorder;

  /// Check if microphone permission is granted
  Future<bool> hasPermission() async {
    return _recorder.hasPermission();
  }

  /// Start recording voice to a temp file
  /// Returns the file path where audio is being saved
  Future<String> startRecording() async {
    final tempDir = await getTemporaryDirectory();
    final timestamp = DateTime.now().millisecondsSinceEpoch;
    final path = '${tempDir.path}/check_in_$timestamp.m4a';

    await _recorder.start(
      const RecordConfig(
        sampleRate: 44100,
      ),
      path: path,
    );

    return path;
  }

  /// Stop recording and return the final file path
  Future<String?> stopRecording() async {
    return _recorder.stop();
  }

  /// Get current amplitude for real-time visualization
  Future<Amplitude> getAmplitude() async {
    return _recorder.getAmplitude();
  }

  /// Check if currently recording
  Future<bool> isRecording() async {
    return _recorder.isRecording();
  }

  /// Delete a recording file
  Future<void> deleteRecording(String path) async {
    final file = File(path);
    if (await file.exists()) {
      await file.delete();
    }
  }

  /// Dispose the recorder - must be called when done
  Future<void> dispose() async {
    await _recorder.dispose();
  }
}
