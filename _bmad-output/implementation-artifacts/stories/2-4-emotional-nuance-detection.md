# Story 2.4: Emotional Nuance Detection

Status: review

## Story

As a user,
I want the app to detect nuanced emotions,
So that I feel truly understood beyond just "happy" or "sad". (FR4)

## Acceptance Criteria

1. **Given** voice processing has completed (edge or cloud), **When** the emotion detection results are generated, **Then** nuanced emotional states are detected (e.g., "guarded", "anxious", "hopeful", "exhausted")
2. **Given** voice processing completes, **When** results are returned, **Then** the primary emotion is identified with a confidence level (0-100%)
3. **Given** voice processing completes, **When** results are returned, **Then** secondary emotions are identified when present (confidence > 50%)
4. **Given** voice processing completes, **When** results are returned, **Then** emotional intensity is measured as mild, moderate, or strong
5. **Given** nuanced results are available, **When** displayed to the user, **Then** results feel accurate (target: 85% alignment with self-reported state per FR4)
6. **Given** a user with speech variations or impairments, **When** voice input is analyzed, **Then** nuance detection still works accurately (NFR33)

## Tasks / Subtasks

- [x] **Task 1: Extend Emotion Detection Result Model** (AC: #1, #2, #3, #4)
  - [x] 1.1 Update `EmotionDetectionResult` in `lib/ml/models/emotion_detection_result.dart`:
    - Add `secondaryEmotions: List<EmotionScore>` — emotions with confidence > 50% (excluding primary)
    - Add `intensity: EmotionIntensity` enum (mild, moderate, strong)
    - `EmotionScore` value class: `{emotion: String, confidence: double}`
    - Keep backward compatibility: existing `primaryEmotion`, `confidence`, `allEmotions` fields unchanged
  - [x] 1.2 Create `EmotionIntensity` enum in same file or a new `emotion_types.dart`:
    - Values: `mild`, `moderate`, `strong`
    - Factory `fromConfidence(double)`: < 0.5 → mild, 0.5–0.75 → moderate, > 0.75 → strong
  - [x] 1.3 Create `EmotionScore` value class:
    - Fields: `emotion: String`, `confidence: double`
    - Used for typed secondary emotion representation
  - **Tests:** 25 tests (EmotionDetectionResult: 16, EmotionIntensity: 4, EmotionScore: 5)

- [x] **Task 2: Update Server CloudEmotionResult Model** (AC: #1, #2, #3, #4)
  - [x] 2.1 Update `moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml`:
    - Add `secondaryEmotions: List<String>` — secondary emotion labels (confidence > 50%)
    - Add `intensity: String` — "mild", "moderate", or "strong"
    - Keep existing fields: `primaryEmotion`, `confidence`, `allEmotions`, `processingTimeMs`
  - [x] 2.2 Run `serverpod generate` to update generated code
  - [x] 2.3 Update `EmotionDetectionService` to populate new fields:
    - Extract secondary emotions from `allEmotions` where confidence > 0.5 (excluding primary)
    - Calculate intensity from primary confidence: < 0.5 → mild, 0.5–0.75 → moderate, > 0.75 → strong
  - **Tests:** 13 server tests (8 existing + 5 new for secondary extraction, intensity, limits)

- [x] **Task 3: Extend CheckInResult Model for Nuance** (AC: #1, #3, #4)
  - [x] 3.1 Update `CheckInResult` in `lib/features/guided_check_in/domain/models/check_in_result.dart`:
    - Add `secondaryEmotions: List<String>` — optional, defaults to `const []`
    - Add `intensity: String` — optional, defaults to `'moderate'`
    - Add `confidence: double` — optional, defaults to `0.7`
    - Preserve ALL existing constructor parameters and computed properties
    - Update `copyWith`, `toJson`, `fromJson`, `==`, `hashCode`
  - [x] 3.2 Update `CheckInRecords` Drift table in `lib/core/database/tables/check_in_records.dart`:
    - Add `secondaryEmotions` column: `TextColumn` storing JSON-encoded list (nullable for migration)
    - Add `intensity` column: `TextColumn` (nullable for migration)
    - Add `confidence` column: `RealColumn` (nullable for migration)
  - [x] 3.3 Run `dart run build_runner build --delete-conflicting-outputs` for Drift codegen
  - [x] 3.4 Update `CheckInDao` in `lib/core/database/daos/check_in_dao.dart`:
    - `saveCheckIn()`: persist new fields
    - `getRecentCheckIns()` / `getAllCheckIns()`: reconstruct new fields
  - [x] 3.5 Update `CheckInRepository` to map new fields between domain and DB
  - **Tests:** 36 CheckInResult tests (24 existing + 12 new), 12 repository tests (9 existing + 3 new)

- [x] **Task 4: Update Emotion Mapping for Nuance** (AC: #1, #3, #4)
  - [x] 4.1 Update `EmotionMapping` in `lib/features/check_in/data/emotion_mapping.dart`:
    - Add `extractSecondaryEmotions(Map<String, double> allEmotions, String primary)` → `List<String>`:
      - Filter `allEmotions` for confidence > 0.5 excluding primary
      - Sort by confidence descending, limit to top 2
    - Add `calculateIntensity(double confidence)` → `String`:
      - < 0.5 → 'mild', 0.5–0.75 → 'moderate', > 0.75 → 'strong'
    - Update `createResult()` to accept and pass through `secondaryEmotions`, `intensity`, `confidence`
  - **Tests:** 16 new EmotionMapping tests (score mapping, tone level, secondary extraction, intensity, createResult)

- [x] **Task 5: Update Edge Processing Pipeline** (AC: #1, #2, #3, #4, #6)
  - [x] 5.1 Update `EdgeProcessingService._mapToCheckInResult()`:
    - Extract secondary emotions from `EmotionDetectionResult.allEmotions`
    - Calculate intensity from primary confidence
    - Pass through to `EmotionMapping.createResult()`
  - [x] 5.2 No changes to `EmotionDetector` interface or `AudioPreprocessor` — they already return `allEmotions` with per-emotion confidence
  - **Tests:** 17 edge processing tests (12 existing + 5 new for nuance extraction)

- [x] **Task 6: Update Cloud Processing Pipeline** (AC: #1, #2, #3, #4)
  - [x] 6.1 Update `CloudProcessingService.processAudio()`:
    - Extract `secondaryEmotions` and `intensity` from `CloudEmotionResult`
    - Pass through to `EmotionMapping.createResult()`
  - [x] 6.2 Update `EmotionDetectionService` (server) to populate `secondaryEmotions` and `intensity` on `CloudEmotionResult`
  - **Tests:** 14 cloud processing tests (10 existing + 4 new for nuance pass-through)

- [x] **Task 7: Update Results Display** (AC: #2, #3, #4, #5)
  - [x] 7.1 Update `ReadinessScoreDisplay` in `lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart`:
    - Show primary emotion with confidence percentage (e.g., "Anxious (78%)")
    - Show secondary emotions when present (e.g., "Also sensing: hopeful, tired")
    - Show intensity indicator (mild/moderate/strong) with visual treatment
    - Use "I'm hearing..." language per UX spec
  - [x] 7.2 Update `VoiceCheckInScreen._buildResultsContent()` to pass new fields to display
  - [x] 7.3 Update `GuidedCheckInScreen` result display if it shows emotions
  - **Tests:** 20 widget tests (12 existing + 8 new for nuance display, accessibility)

- [x] **Task 8: Accessibility** (AC: #5, #6)
  - [x] 8.1 Secondary emotions: Semantics label includes all detected emotions
  - [x] 8.2 Intensity indicator: Accessible label (e.g., "Strong intensity anxious")
  - [x] 8.3 Confidence percentage: Accessible, screen reader friendly
  - [x] 8.4 Speech variations: Verify detection works with varied input (NFR33) — test with different emotion profiles
  - **Tests:** Accessibility semantics included in Task 7 widget tests (labels for primary, secondary, intensity)

## Dev Notes

### Critical: Extend Existing Models — DO NOT Create New Pipelines

This story enriches the EXISTING edge and cloud processing pipelines with nuance data (secondary emotions, intensity, confidence). It does NOT create new processing paths. The `allEmotions: Map<String, double>` data already exists in both `EmotionDetectionResult` (edge) and `CloudEmotionResult` (server) — the nuance extraction is a post-processing step on data that's already computed.

### Architecture Decision: Nuance as Post-Processing, Not Model Change

The current ML models (both simulated server-side `EmotionDetectionService` and the TFLite edge `EmotionDetector` interface) already return `allEmotions: Map<String, double>` with confidence scores for all 10 emotions. Story 2.4 extracts nuance from this existing data:
- **Secondary emotions** = emotions with confidence > 50% (excluding primary)
- **Intensity** = derived from primary emotion's confidence level
- **No ML model changes required** — just smarter interpretation of existing output

### Emotion Labels (Current 10)
```
calm, content, focused, energized, mixed, tired, anxious, stressed, sad, overwhelmed
```
These are the labels used by both `EmotionDetector.emotionLabels` (edge) and `EmotionDetectionService._emotionProfiles` (server). Story 2.4 does NOT add new emotion labels — it extracts secondary and intensity from the existing set.

### Backward Compatibility: Critical

`CheckInResult` is used by:
- `GuidedCheckInScreen` (Story 1.8)
- `VoiceCheckInScreen` (Stories 2.1-2.3)
- `CheckInRepository` (Story 2.2)
- `GuidedCheckInRepository` (Story 1.8, SharedPreferences)
- `ReadinessScoreDisplay` widget (Story 1.8)

New fields MUST have defaults so all existing code continues working:
- `secondaryEmotions: const []`
- `intensity: 'moderate'`
- `confidence: 0.7`

### Database Migration

Adding nullable columns to `CheckInRecords` Drift table. Drift handles nullable columns as backward-compatible additions — existing rows will have `null` values for new columns, which the repository maps to defaults.

After changing tables/DAOs, run: `dart run build_runner build --delete-conflicting-outputs`

### Code Reuse — DO NOT Duplicate

| Component | Location | How to Reuse |
|-----------|----------|-------------|
| `EmotionMapping.createResult()` | `check_in/data/emotion_mapping.dart` | Extend signature to accept `secondaryEmotions`, `intensity`, `confidence` |
| `EmotionDetectionResult` | `ml/models/emotion_detection_result.dart` | Add fields, keep existing interface |
| `CloudEmotionResult` | `moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml` | Add fields, regenerate |
| `EdgeProcessingService._mapToCheckInResult()` | `check_in/data/edge_processing_service.dart` | Extract nuance before mapping |
| `CloudProcessingService.processAudio()` | `check_in/data/cloud_processing_service.dart` | Extract nuance from server response |
| `CheckInRepository` | `check_in/data/check_in_repository.dart` | Map new fields in `_toResult()` and `saveResult()` |
| `ReadinessScoreDisplay` | `guided_check_in/presentation/widgets/readiness_score_display.dart` | Extend to show secondary emotions, intensity |

### Nuance Extraction Logic

```dart
// Secondary emotions: confidence > 50%, excluding primary, sorted desc, max 2
List<String> extractSecondary(Map<String, double> allEmotions, String primary) {
  return allEmotions.entries
      .where((e) => e.key != primary && e.value > 0.5)
      .toList()
      ..sort((a, b) => b.value.compareTo(a.value))
      .take(2)
      .map((e) => e.key)
      .toList();
}

// Intensity from primary confidence
String calculateIntensity(double confidence) {
  if (confidence > 0.75) return 'strong';
  if (confidence >= 0.5) return 'moderate';
  return 'mild';
}
```

### UX Display Requirements

Per UX spec: "I'm hearing..." language reflecting detected state:
- Primary: "I'm hearing **anxious** energy in your voice (78% confidence)"
- Secondary: "Also sensing: hopeful, tired"
- Intensity: Subtle visual indicator (not text-heavy) — could be icon size, color saturation, or label
- When no secondary emotions: Don't show the "Also sensing" section
- When confidence < 50% for secondary: Don't show that secondary

### Serverpod Version: 2.9.2

```bash
# Generate after updating protocol YAML
dart pub global activate serverpod_cli 2.9.2
cd moodvoice_server && serverpod generate
```

### Testing Patterns

- `SharedPreferences.setMockInitialValues({})` for tests using guided check-in repo
- `ProviderScope(overrides: [...])` for provider tests
- `LD_LIBRARY_PATH=.lib` for Drift/SQLCipher database tests (WSL2 needs libsqlite3.so symlink)
- `simulateDelay: false` for EmotionDetectionService tests
- `UncontrolledProviderScope` + `ProviderContainer` for FutureProvider widget tests
- `Completer<T>().future` for never-completing processors in widget tests
- `runAsync` + `pump` instead of `pumpAndSettle()` for CircularProgressIndicator tests

### Drift DateTime Gotcha

Drift stores DateTime as Unix timestamps. Reconstructed DateTime loses UTC flag. Use `.toUtc()` in test comparisons:
```dart
expect(result.timestamp.toUtc(), equals(original.timestamp.toUtc()));
```

### Project Structure Notes

Modified files (no new feature directories):
```
moodvoice_flutter/lib/
├── ml/models/
│   └── emotion_detection_result.dart  # Add secondary, intensity, EmotionScore
├── features/
│   ├── check_in/data/
│   │   ├── emotion_mapping.dart       # Add extractSecondary, calculateIntensity
│   │   ├── edge_processing_service.dart  # Pass nuance through
│   │   ├── cloud_processing_service.dart # Extract nuance from CloudEmotionResult
│   │   └── check_in_repository.dart   # Map new fields
│   └── guided_check_in/
│       ├── domain/models/
│       │   └── check_in_result.dart   # Add secondaryEmotions, intensity, confidence
│       └── presentation/widgets/
│           └── readiness_score_display.dart  # Show nuance in UI
├── core/database/
│   ├── tables/check_in_records.dart   # Add columns
│   └── daos/check_in_dao.dart         # Map new columns

moodvoice_server/lib/src/
├── protocol/
│   └── cloud_emotion_result.yaml      # Add secondaryEmotions, intensity
└── services/
    └── emotion_detection_service.dart  # Populate new fields
```

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.4] — Story requirements, AC, dependencies
- [Source: _bmad-output/planning-artifacts/architecture.md#Voice Processing] — Dual pipeline, TFLite edge, Serverpod cloud
- [Source: _bmad-output/planning-artifacts/architecture.md#Security Architecture] — SQLCipher, data encryption
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Phase 3] — "I'm hearing..." language, calm processing animation
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Adaptive Tone Response] — Standard/Neutral/Clinical tone levels
- [Source: _bmad-output/implementation-artifacts/stories/2-3-cloud-voice-processing.md] — Cloud pipeline, EmotionMapping, testing patterns
- [Source: _bmad-output/implementation-artifacts/stories/2-2-edge-voice-processing.md] — Edge pipeline, EmotionDetectionResult, VoiceProcessor pattern

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6

### Debug Log References

- Serverpod CLI required reactivation with Flutter's Dart SDK (3.5.4) due to system Dart (3.10.9) incompatibility
- Pre-existing test failures: `tutorial_overlay_test.dart` (TypeError), `check_in_repository_test.dart` (requires `LD_LIBRARY_PATH=.lib` for WSL2 libsqlite3), server integration tests (require Docker/Postgres)

### Completion Notes List

- Task 1: Added `EmotionIntensity` enum, `EmotionScore` value class, and extended `EmotionDetectionResult` with `secondaryEmotions` and `intensity` fields (defaults for backward compat). 25 tests pass.
- Task 2: Updated `cloud_emotion_result.yaml` with `secondaryEmotions: List<String>` and `intensity: String`. Ran `serverpod generate`. Updated `EmotionDetectionService` to extract secondary emotions and calculate intensity. 13 server tests pass.
- Task 3: Extended `CheckInResult` with `secondaryEmotions`, `intensity`, `confidence` (all with defaults). Added nullable Drift columns, ran codegen, updated DAO and Repository for persistence. 36 model + 12 repository tests pass.
- Task 4: Added `extractSecondaryEmotions()` and `calculateIntensity()` to `EmotionMapping`. Extended `createResult()` signature. Created new test file with 16 tests.
- Task 5: Updated `EdgeProcessingService._mapToCheckInResult()` to extract nuance from `EmotionDetectionResult.allEmotions`. 17 tests pass.
- Task 6: Updated `CloudProcessingService.processAudio()` to pass `secondaryEmotions`, `intensity`, and `confidence` from `CloudEmotionResult`. Fixed 3 test files with missing constructor args. 14 tests pass.
- Task 7: Extended `ReadinessScoreDisplay` with nuance display: "I'm hearing X energy (Y%)", intensity indicator, "Also sensing: ..." for secondary emotions. Updated both `VoiceCheckInScreen` and `GuidedCheckInScreen` to pass new fields. 20 widget tests pass.
- Task 8: Added Semantics labels for primary emotion with confidence, intensity indicator, and secondary emotions. All accessibility assertions pass in Task 7 widget tests.

### File List

**Modified (source):**
- moodvoice_flutter/lib/ml/models/emotion_detection_result.dart
- moodvoice_flutter/lib/features/guided_check_in/domain/models/check_in_result.dart
- moodvoice_flutter/lib/features/check_in/data/emotion_mapping.dart
- moodvoice_flutter/lib/features/check_in/data/edge_processing_service.dart
- moodvoice_flutter/lib/features/check_in/data/cloud_processing_service.dart
- moodvoice_flutter/lib/features/check_in/data/check_in_repository.dart
- moodvoice_flutter/lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart
- moodvoice_flutter/lib/features/check_in/presentation/screens/voice_check_in_screen.dart
- moodvoice_flutter/lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart
- moodvoice_flutter/lib/core/database/tables/check_in_records.dart
- moodvoice_flutter/lib/core/database/daos/check_in_dao.dart
- moodvoice_server/lib/src/protocol/cloud_emotion_result.yaml
- moodvoice_server/lib/src/services/emotion_detection_service.dart

**Generated (auto):**
- moodvoice_server/lib/src/generated/cloud_emotion_result.dart
- moodvoice_server/lib/src/generated/protocol.dart
- moodvoice_server/lib/src/generated/protocol.yaml
- moodvoice_server/lib/src/generated/endpoints.dart
- moodvoice_client/lib/src/protocol/cloud_emotion_result.dart
- moodvoice_client/lib/src/protocol/protocol.dart
- moodvoice_client/lib/src/protocol/client.dart
- moodvoice_flutter/lib/core/database/app_database.g.dart
- moodvoice_flutter/lib/core/database/daos/check_in_dao.g.dart

**Modified (tests):**
- moodvoice_flutter/test/ml/models/emotion_detection_result_test.dart
- moodvoice_flutter/test/features/guided_check_in/domain/models/check_in_result_test.dart
- moodvoice_flutter/test/features/check_in/data/edge_processing_service_test.dart
- moodvoice_flutter/test/features/check_in/data/cloud_processing_service_test.dart
- moodvoice_flutter/test/features/check_in/data/check_in_repository_test.dart
- moodvoice_flutter/test/features/guided_check_in/presentation/widgets/readiness_score_display_test.dart
- moodvoice_flutter/test/features/check_in/providers/edge_processing_providers_test.dart
- moodvoice_flutter/test/features/check_in/providers/cloud_providers_test.dart
- moodvoice_flutter/test/features/check_in/data/offline_capability_test.dart
- moodvoice_server/test/unit/services/emotion_detection_service_test.dart

**New (tests):**
- moodvoice_flutter/test/features/check_in/data/emotion_mapping_test.dart

## Change Log

| Date | Change |
|------|--------|
| 2026-02-10 | Story 2.4 created: Emotional nuance detection extending existing pipelines with secondary emotions, intensity levels, confidence display. 8 tasks, post-processing on existing allEmotions data. |
| 2026-02-10 | Story 2.4 implemented: All 8 tasks complete. Extended EmotionDetectionResult, CloudEmotionResult, CheckInResult, EmotionMapping, edge/cloud pipelines, ReadinessScoreDisplay, DB schema. 153 tests (25+13+36+12+16+17+14+20). |
