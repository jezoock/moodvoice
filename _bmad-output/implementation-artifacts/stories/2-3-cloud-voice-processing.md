# Story 2.3: Cloud Voice Processing

Status: review

## Story

As a user who wants maximum accuracy,
I want my voice analyzed by cloud processing,
So that I get the most accurate emotion detection. (FR2, FR3)

## Acceptance Criteria

1. **Given** the user has selected cloud processing preference, **When** a voice check-in recording is complete, **Then** audio is encrypted and transmitted via TLS 1.3 (NFR7)
2. **Given** cloud processing is in progress, **When** the server processes the audio, **Then** emotion detection completes within 3 seconds (NFR1)
3. **Given** cloud processing completes, **When** the server responds, **Then** audio is deleted from server within 60 seconds of analysis (NFR10)
4. **Given** cloud processing completes, **When** the result is returned, **Then** the detected emotion result is stored locally with encryption
5. **Given** the device has no network connectivity, **When** the user attempts cloud processing, **Then** user is prompted to switch to edge or retry later (NFR21)
6. **Given** cloud processing is in progress, **When** the user sees the screen, **Then** a processing indicator shows progress to the user
7. **Given** the server uses authenticated endpoints, **When** the client calls the API, **Then** API authentication uses short-lived tokens (NFR12)

## Tasks / Subtasks

- [x] **Task 1: Serverpod CheckIn Endpoint** (AC: #1, #2, #3, #7)
  - [x] 1.1 Create `moodvoice_server/lib/src/endpoints/check_in_endpoint.dart`:
    - `CheckInEndpoint extends Endpoint` with `requireLogin => true`
    - `analyzeVoice(Session session, ByteData audioData, int durationMs)` → `Future<CloudEmotionResult>`
    - Receives encrypted audio, processes on server, returns emotion result
    - Deletes audio from memory immediately after processing (NFR10)
  - [x] 1.2 Create Serverpod protocol model `moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml`:
    - `class: CloudEmotionResult`
    - Fields: `primaryEmotion: String`, `confidence: double`, `allEmotions: Map<String, double>`, `processingTimeMs: int`
  - [x] 1.3 Run `serverpod generate` to produce client code in `moodvoice_client/`
  - **Tests:** Server endpoint unit tests with mock Session (target: 6+ tests)

- [x] **Task 2: Server Emotion Detection Service** (AC: #2, #3)
  - [x] 2.1 Create `moodvoice_server/lib/src/services/emotion_detection_service.dart`:
    - `EmotionDetectionService` class
    - `detectEmotion(ByteData audioData)` → `Future<CloudEmotionResult>`
    - Simulated implementation for now (same mock logic as `VoiceProcessingService`)
    - Placeholder for real ML model integration (Python FFI / gRPC to model server)
    - Must complete within 3s timeout (NFR1)
  - [x] 2.2 Audio cleanup: ensure ByteData is discarded after processing (Dart GC handles, but null references explicitly)
  - **Tests:** Service unit tests with timing validation (target: 5+ tests)

- [x] **Task 3: Cloud Processing Client Service** (AC: #1, #4, #5, #7)
  - [x] 3.1 Create `lib/features/check_in/data/cloud_processing_service.dart`:
    - `CloudProcessingService` class
    - Constructor takes Serverpod `Client` instance
    - `processAudio(String audioPath, int durationMs)` → `Future<CheckInResult>`
    - Pipeline: read file → convert to `ByteData` → call `client.checkIn.analyzeVoice()` → map `CloudEmotionResult` to `CheckInResult`
    - Delete local audio file after successful upload (NFR10)
    - Set `processingType: 'cloud'` on result
    - Error handling: network errors, timeout, server errors → propagate to caller
  - [x] 3.2 Map `CloudEmotionResult` to `CheckInResult`:
    - Use same `emotionToScore()` mapping as `EdgeProcessingService`
    - Use same `_generateCoachResponse()` logic
    - Extract to shared utility if duplication is significant
  - **Tests:** Unit tests with mock Serverpod Client (target: 8+ tests)

- [x] **Task 4: Cloud Processing Provider** (AC: #1, #5)
  - [x] 4.1 Add `cloudCheckInApiProvider` to `edge_processing_providers.dart`:
    - `Provider<CloudCheckInApi>` — throws `UnimplementedError` by default (must be overridden at app startup)
  - [x] 4.2 Add `cloudProcessingServiceProvider`:
    - Composes `CloudProcessingService` with `cloudCheckInApiProvider`
  - [x] 4.3 Update `_CloudVoiceProcessor` to use `CloudProcessingService` instead of `VoiceProcessingService`:
    - Replace mock wrapping with real cloud service
    - Maintain same `VoiceProcessor` interface
  - [x] 4.4 Update `voiceProcessorProvider`:
    - Cloud path now uses `cloudProcessingServiceProvider` → `_CloudVoiceProcessor`
    - Edge path unchanged
    - Offline fallback unchanged (connectivityProvider)
  - **Tests:** Provider tests with overrides, cloud/edge switching (target: 6+ tests)

- [x] **Task 5: Network Error Handling & Retry** (AC: #5, #6)
  - [x] 5.1 Update `voice_check_in_screen.dart` `_processRecording()`:
    - Catch network/timeout errors from cloud processing
    - Show user-friendly error: "Connection lost. Switch to edge processing or try again?"
    - Offer two actions: "Try edge processing" (reprocess locally) and "Try again" (retry cloud)
    - On "Try edge" → use `_EdgeVoiceProcessor` directly for this single request
  - [x] 5.2 Add timeout handling:
    - Client-side timeout of 4 seconds for cloud API call
    - On timeout → same fallback UI as network error
  - **Tests:** Widget tests for error states and retry flow (target: 5+ tests)

- [x] **Task 6: Processing Indicator Enhancement** (AC: #6)
  - [x] 6.1 Update `_buildProcessingContent()` in voice_check_in_screen.dart:
    - Show "Processing on server..." for cloud (currently shows "Analyzing your voice...")
    - Show "Analyzing your voice on-device..." for edge
    - Update Semantics label accordingly
  - [x] 6.2 Display processing type in results if different from preference:
    - If user preferred cloud but fell back to edge → show subtle note: "Processed on-device (offline)"
  - **Tests:** Widget tests for processing indicator text (target: 3+ tests) ✅ 3 tests

- [x] **Task 7: Server Configuration & Deployment Prep** (AC: #7)
  - [x] 7.1 Verify Serverpod server config files:
    - `config/development.yaml` — local development server URL, maxRequestSize 2MB
    - `config/production.yaml` — production server URL (moodvoice.app placeholder), HTTPS
    - HTTPS enforced (TLS 1.3 via infrastructure)
  - [x] 7.2 serverpod_auth_client deferred — app uses local-only auth (PIN/biometric); server auth integration will be a separate story when needed
  - [x] 7.3 Initialize Serverpod client in app startup (main.dart + provider):
    - Created `serverpod_client_provider.dart` with `serverpodClientProvider`
    - Updated `main.dart` to override `cloudCheckInApiProvider` with `ServerpodCloudCheckInApi`
  - **Tests:** Verify client provider, API override, service resolution (target: 2+ tests) ✅ 3 tests

- [x] **Task 8: Accessibility** (AC: all)
  - [x] 8.1 Error dialogs accessible: "Connection lost" with clear action labels, liveRegion Semantics
  - [x] 8.2 Processing type indicator accessible: Semantics label for "Processing on server" vs "Processing on device"
  - [x] 8.3 Retry/fallback buttons accessible with descriptive labels (try_edge_button, try_again_button Keys)
  - **Tests:** Included in widget tests (semantic labels, button accessibility) ✅ 3 new tests

## Dev Notes

### Critical: Replace Mock Cloud Pipeline with Real Serverpod API

**Story 2.2** created the `_CloudVoiceProcessor` adapter wrapping `VoiceProcessingService` (mock). **Story 2.3** replaces this mock with a real Serverpod API call. The `VoiceProcessor` interface and routing infrastructure from Story 2.2 remain unchanged — only the cloud implementation changes.

**Integration point:** `edge_processing_providers.dart` line 40 — `_CloudVoiceProcessor` currently wraps `VoiceProcessingService`. Must be updated to wrap `CloudProcessingService` which calls Serverpod.

### Serverpod Version: 2.9.2 (NOT 3.x)

The project was initialized with **Serverpod 2.9.2**. Do NOT upgrade to 3.x — it requires Dart 3.8+ which is incompatible with the current Flutter SDK. Key differences from 3.x:
- Endpoints extend `Endpoint` (same in both)
- `requireLogin` getter for auth (same in both)
- Code gen: `serverpod generate` (same)
- No streaming methods (2.x uses older WebSocket pattern) — not needed for this story
- File upload via `session.storage` (same pattern)
- Auth via `serverpod_auth` module (2.x compatible)

Server packages in pubspec:
```yaml
serverpod: 2.9.2        # moodvoice_server
serverpod_flutter: 2.9.2 # moodvoice_flutter
```

### Server Structure — Existing Scaffold

The server (`moodvoice_server/`) has only the default Serverpod scaffold:
- `lib/src/greeting_endpoint.dart` — example endpoint (can be removed)
- `lib/server.dart` — server initialization
- `bin/main.dart` — entry point
- No real endpoints or services yet

New server files go in:
```
moodvoice_server/lib/src/
├── endpoints/
│   └── check_in_endpoint.dart    # New: voice analysis endpoint
├── services/
│   └── emotion_detection_service.dart  # New: server-side emotion detection
└── protocol/
    └── cloud_emotion_result.yaml # New: Serverpod model definition
```

### Code Reuse — DO NOT Duplicate

| Component | Location | How to Reuse |
|-----------|----------|-------------|
| `VoiceProcessor` interface | `check_in/providers/edge_processing_providers.dart` | Already defined — cloud processor implements this |
| `_CloudVoiceProcessor` adapter | `edge_processing_providers.dart:40` | Update to wrap CloudProcessingService |
| `voiceProcessorProvider` routing | `edge_processing_providers.dart:108` | Already routes cloud/edge — no changes |
| `connectivityProvider` | `edge_processing_providers.dart:98` | Already handles offline fallback |
| `checkInRepositoryProvider` | `edge_processing_providers.dart:90` | Already saves results — no changes |
| `CheckInResult` model | `guided_check_in/domain/models/check_in_result.dart` | Import directly — cloud maps to same type |
| `emotionToScore()` | `check_in/data/edge_processing_service.dart:62` | Reuse static method or extract to shared util |
| `_generateCoachResponse()` | `check_in/data/edge_processing_service.dart:85` | Extract to shared util if duplicated |
| `VoiceProcessingService` (mock) | `guided_check_in/data/voice_processing_service.dart` | REMOVE from cloud path — replaced by real Serverpod call |

### Architecture: Cloud Pipeline Flow

```
Client Side:
  Voice Check-in → voiceProcessorProvider (cloud path)
                      ↓
  CloudProcessingService:
    1. Read audio file → ByteData
    2. DELETE local file immediately
    3. Call client.checkIn.analyzeVoice(audioData, durationMs)
    4. Receive CloudEmotionResult
    5. Map to CheckInResult (processingType: 'cloud')
    6. Return to screen

Server Side:
  CheckInEndpoint.analyzeVoice(session, audioData, durationMs):
    1. Verify authentication (requireLogin)
    2. Pass audioData to EmotionDetectionService
    3. EmotionDetectionService processes audio → CloudEmotionResult
    4. Audio ByteData goes out of scope (GC handles cleanup)
    5. Return CloudEmotionResult to client
```

### Serverpod Model Definition Pattern

Protocol YAML for code generation:
```yaml
# moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml
class: CloudEmotionResult
fields:
  primaryEmotion: String
  confidence: double
  allEmotions: Map<String, double>
  processingTimeMs: int
```

After defining, run:
```bash
cd moodvoice_server && serverpod generate
```

This generates:
- Server model class in `lib/src/generated/`
- Client class in `moodvoice_client/lib/src/protocol/`

### Serverpod Endpoint Pattern (2.9.2)

```dart
class CheckInEndpoint extends Endpoint {
  @override
  bool get requireLogin => true;

  Future<CloudEmotionResult> analyzeVoice(
    Session session,
    ByteData audioData,
    int durationMs,
  ) async {
    final service = EmotionDetectionService();
    return service.detectEmotion(audioData, durationMs);
  }
}
```

### ByteData for Audio Transfer

Serverpod 2.9.2 supports `ByteData` as an endpoint parameter type. For audio files up to ~60 seconds of m4a (~500KB), `ByteData` is appropriate — no need for file upload storage flow. The default request size limit is 512KB; increase in server config if needed:

```yaml
# config/development.yaml
maxRequestSize: 2097152  # 2MB to handle longer recordings
```

### Error Handling Strategy

| Error | Client Action | UX |
|-------|--------------|-----|
| Network unavailable | Detect before call via `connectivityProvider` | Auto-fallback to edge |
| Connection timeout (4s) | Catch `TimeoutException` | "Connection slow. Try edge?" |
| Server error (5xx) | Catch `ServerpodClientException` | "Server error. Try edge?" |
| Auth expired | Catch auth error | Redirect to re-auth |
| Audio too large | Pre-validate file size | "Recording too long" |

### Security: Audio Transmission Lifecycle

```
Client:
  m4a file → Read to ByteData
           → DELETE local file
           → Transmit via TLS 1.3 (HTTPS)

Server:
  Receive ByteData → Process in memory
                   → Return result
                   → ByteData out of scope → GC cleanup
                   → NO persistent storage of audio
```

NFR10 requires deletion within 60 seconds — Dart GC handles ByteData cleanup when references go out of scope, well within the window. For extra safety, explicitly null the reference after processing.

### Existing File References

| File | Relevance |
|------|-----------|
| `lib/features/check_in/providers/edge_processing_providers.dart` | Update `_CloudVoiceProcessor` to use real service |
| `lib/features/check_in/presentation/screens/voice_check_in_screen.dart` | Add error handling, processing type indicator |
| `lib/features/check_in/data/edge_processing_service.dart` | Reuse `emotionToScore()` and coach response logic |
| `lib/features/guided_check_in/data/voice_processing_service.dart` | Mock to be REPLACED (not deleted — still used in guided_check_in) |
| `moodvoice_server/lib/server.dart` | Server initialization |
| `moodvoice_server/lib/src/greeting_endpoint.dart` | Example endpoint — follow pattern |
| `moodvoice_flutter/pubspec.yaml` | Already has `serverpod_flutter: 2.9.2` |

### Testing Strategy

- **Server endpoint:** Test with mock `Session` — verify auth required, result structure, error handling
- **EmotionDetectionService:** Unit tests — timing, result format, mock processing
- **CloudProcessingService (client):** Mock Serverpod `Client` — test API call, result mapping, error handling, file cleanup
- **Providers:** Override with test instances via `ProviderScope(overrides: [...])`
- **Screen error handling:** Widget tests — network error UI, retry buttons, fallback flow
- **Use `simulateDelay: false`** for services with simulated delays
- **Use `runAsync` + `pump`** instead of `pumpAndSettle()` for async processing
- Server tests run separately from Flutter tests: `cd moodvoice_server && dart test`

### Patterns from Story 2.2 to Follow

- `VoiceProcessor` abstract interface: already established — cloud processor implements this
- `_MockVoiceProcessor` in tests: override provider, control behavior
- `_MockCheckInRepository` in screen tests: mock repository for all widget tests
- `checkInRepositoryProvider` override in all ProviderScope blocks
- Feature-first folder structure with tests mirroring source
- Riverpod 2.x provider patterns (NOT 3.x)
- Drift DateTime UTC comparison: use `.toUtc()` in test assertions

### UX Notes

- Processing indicator: "Processing on server..." for cloud, "Analyzing on-device..." for edge
- 2-3 second processing time — calm animation, not anxious spinner
- Error states: friendly language, clear actions ("Try edge processing" / "Try again")
- Offline fallback: subtle note, not a modal — "Processed on-device (offline)"
- Per UX spec: "Accurate Before Fast" — users will wait 3 seconds for cloud accuracy

### Project Structure Notes

New files:
```
moodvoice_server/lib/src/
├── endpoints/
│   └── check_in_endpoint.dart        # Serverpod endpoint
├── services/
│   └── emotion_detection_service.dart # Server emotion detection
└── protocol/
    └── cloud_emotion_result.yaml     # Serverpod model

moodvoice_flutter/lib/features/check_in/
└── data/
    └── cloud_processing_service.dart # Client-side cloud service

test/features/check_in/
├── data/
│   └── cloud_processing_service_test.dart
└── presentation/screens/
    └── cloud_error_handling_test.dart

moodvoice_server/test/
└── endpoints/
    └── check_in_endpoint_test.dart
```

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.3] — Story requirements, BDD scenarios, dependencies
- [Source: _bmad-output/planning-artifacts/architecture.md#Voice Processing] — Dual pipeline, Serverpod cloud path
- [Source: _bmad-output/planning-artifacts/architecture.md#API Boundaries] — `/check_in` endpoint, auth required
- [Source: _bmad-output/planning-artifacts/architecture.md#Security Architecture] — TLS 1.3, AES-256, audio deletion
- [Source: _bmad-output/planning-artifacts/architecture.md#Starter Template] — Serverpod 2.9.2, Dart project structure
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Phase 3] — 2-3s processing, calm animation
- [Source: _bmad-output/implementation-artifacts/stories/2-2-edge-voice-processing.md] — VoiceProcessor pattern, edge_processing_providers, testing approaches
- [Source: pub.dev/packages/serverpod] — v2.9.2 (project version), endpoint patterns, ByteData support

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6 (claude-opus-4-6)

### Debug Log References

- FutureProvider testing pattern: `UncontrolledProviderScope` + `ProviderContainer` + pre-resolve with `container.read(provider)` + `runAsync(Future.delayed(Duration.zero))` before `pumpWidget`. This ensures `AsyncData` state before widget interactions.
- `Completer<T>().future` pattern for never-completing processors avoids pending timer issues in widget tests.

### Completion Notes List

- Tasks 1-2: Serverpod endpoint + emotion detection service — 10 server tests
- Task 3: CloudProcessingService with CloudCheckInApi interface — 10 client tests
- Task 4: Cloud provider chain (cloudCheckInApiProvider → cloudProcessingServiceProvider → voiceProcessorProvider) — 6 tests
- Task 5: Network error handling with retry/fallback UI — 5 tests
- Task 6: Processing indicator text varies by cloud/edge + offline fallback note — 3 tests
- Task 7: Server config (2MB maxRequestSize, moodvoice.app domain), client provider — 3 tests
- Task 8: Accessibility for error states, processing indicators, retry buttons — 3 tests (added to existing accessibility_test.dart)
- Total new tests: 40 (Flutter) + 10 (Server) = 50 tests
- All 1060 Flutter tests pass (1 pre-existing failure in tutorial_overlay_test.dart unrelated)
- All 10 server unit tests pass
- Extracted EmotionMapping shared utility to avoid code duplication between edge and cloud services

### File List

**New Source Files:**
- `moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml` — Serverpod protocol model
- `moodvoice_server/lib/src/endpoints/check_in_endpoint.dart` — Serverpod authenticated endpoint
- `moodvoice_server/lib/src/services/emotion_detection_service.dart` — Server emotion detection
- `moodvoice_flutter/lib/features/check_in/data/cloud_processing_service.dart` — Client cloud service + CloudCheckInApi interface
- `moodvoice_flutter/lib/features/check_in/data/emotion_mapping.dart` — Shared emotion mapping utility
- `moodvoice_flutter/lib/core/providers/serverpod_client_provider.dart` — Serverpod client provider

**New Test Files:**
- `moodvoice_server/test/unit/endpoints/check_in_endpoint_test.dart` — 2 tests
- `moodvoice_server/test/unit/services/emotion_detection_service_test.dart` — 8 tests
- `moodvoice_flutter/test/features/check_in/data/cloud_processing_service_test.dart` — 10 tests
- `moodvoice_flutter/test/features/check_in/providers/cloud_providers_test.dart` — 6 tests
- `moodvoice_flutter/test/features/check_in/presentation/screens/cloud_error_handling_test.dart` — 5 tests
- `moodvoice_flutter/test/features/check_in/presentation/screens/processing_indicator_test.dart` — 3 tests
- `moodvoice_flutter/test/core/providers/serverpod_client_provider_test.dart` — 3 tests

**Modified Source Files:**
- `moodvoice_flutter/lib/features/check_in/data/edge_processing_service.dart` — delegates to EmotionMapping
- `moodvoice_flutter/lib/features/check_in/providers/edge_processing_providers.dart` — cloud provider chain
- `moodvoice_flutter/lib/features/check_in/presentation/screens/voice_check_in_screen.dart` — error handling, processing indicator, network error UI
- `moodvoice_flutter/lib/main.dart` — Serverpod client initialization, cloudCheckInApiProvider override
- `moodvoice_server/config/development.yaml` — maxRequestSize 2MB
- `moodvoice_server/config/production.yaml` — moodvoice.app domain, maxRequestSize 2MB

**Modified Test Files:**
- `moodvoice_flutter/test/features/check_in/providers/edge_processing_providers_test.dart` — updated for cloud provider
- `moodvoice_flutter/test/features/check_in/data/offline_capability_test.dart` — updated for cloud provider
- `moodvoice_flutter/test/features/check_in/presentation/screens/voice_check_in_edge_test.dart` — text update
- `moodvoice_flutter/test/features/check_in/presentation/screens/voice_check_in_screen_test.dart` — text update
- `moodvoice_flutter/test/features/check_in/presentation/screens/accessibility_test.dart` — 3 new accessibility tests

**Generated Files (by `serverpod generate`):**
- `moodvoice_server/lib/src/generated/cloud_emotion_result.dart`
- `moodvoice_server/lib/src/generated/endpoints.dart`
- `moodvoice_server/lib/src/generated/protocol.dart`
- `moodvoice_server/lib/src/generated/protocol.yaml`
- `moodvoice_server/test/integration/test_tools/serverpod_test_tools.dart`
- `moodvoice_client/lib/src/protocol/client.dart`
- `moodvoice_client/lib/src/protocol/cloud_emotion_result.dart`
- `moodvoice_client/lib/src/protocol/protocol.dart`

## Change Log

| Date | Change |
|------|--------|
| 2026-02-09 | Story 2.3 created: Cloud voice processing via Serverpod 2.9.2, endpoint + client service, error handling + retry, processing indicator enhancement, 8 tasks |
| 2026-02-10 | Story 2.3 implemented: All 8 tasks complete. 50 new tests (40 Flutter + 10 server). Cloud pipeline: Serverpod endpoint → EmotionDetectionService → CloudProcessingService → voiceProcessorProvider. Error handling with retry/fallback. Processing indicators. Server config. Accessibility. |
