# Story 2.1: Voice Check-In Initiation

Status: review

## Story

As a user,
I want to start a voice check-in by speaking naturally,
So that I can share how I'm feeling without structured prompts. (FR1, FR6)

## Acceptance Criteria

1. **Given** the user is authenticated and on the home screen, **When** the user taps the check-in button, **Then** the microphone activates in foreground only (no background recording)
2. **Given** the microphone is active, **When** the user speaks, **Then** visual feedback shows the app is listening (waveform or amplitude indicator) and the user can speak naturally without prompts or structured questions
3. **Given** the user is recording, **When** they pause for a sufficient duration, **Then** the app detects silence and offers to stop recording (silence detection)
4. **Given** the user is recording, **When** they tap the stop button, **Then** recording stops immediately (manual stop)
5. **Given** recording is in progress, **When** the duration is displayed, **Then** it shows elapsed time in MM:SS format
6. **Given** the user has started a check-in, **When** they want to cancel, **Then** the check-in can be cancelled at any point and the audio file is deleted
7. **Given** any user interaction occurs, **When** the UI responds, **Then** all interactions respond within 100ms (NFR4)

## Tasks / Subtasks

- [x] **Task 1: Voice Check-In Feature Structure** (AC: all) ✅ 20 tests passing
  - [x] 1.1 Create `lib/features/check_in/` feature folder with standard structure:
    - `data/` - CheckInRepository, VoiceCheckInService
    - `domain/models/` - VoiceCheckInState, CheckInSession
    - `presentation/screens/` - VoiceCheckInScreen
    - `presentation/widgets/` - CheckInButton, VoiceWaveform, RecordingControls
    - `providers/` - Riverpod providers
  - [x] 1.2 Create `CheckInSession` domain model:
    - `id: String` (UUID)
    - `audioPath: String?`
    - `startedAt: DateTime`
    - `stoppedAt: DateTime?`
    - `durationMs: int`
    - `status: CheckInSessionStatus` enum (idle, recording, stopped, processing, completed, cancelled)
    - `copyWith()`, `toJson()`, `fromJson()`
  - [x] 1.3 Create `VoiceCheckInState` domain model:
    - `session: CheckInSession?`
    - `isRecording: bool`
    - `recordingDuration: Duration`
    - `amplitude: double` (0.0-1.0 normalized)
    - `silenceDetected: bool`
    - `error: String?`
    - `copyWith()` with `clearError` and `clearSession` helpers
  - **Tests:** Unit tests for domain models (target: 15+ tests) → 20 tests

- [x] **Task 2: Voice Check-In Service** (AC: #1, #3, #4, #6) ✅ 17 tests passing
  - [x] 2.1 Create `voice_check_in_service.dart` in `data/`:
    - Wraps existing `VoiceCaptureService` from `guided_check_in` feature (DO NOT duplicate - import and reuse)
    - `startCheckIn()` → starts recording, returns `CheckInSession`
    - `stopCheckIn()` → stops recording, returns updated session with audio path
    - `cancelCheckIn()` → stops recording, deletes audio file, returns cancelled session
    - `getAmplitude()` → returns normalized amplitude (0.0-1.0)
    - `hasPermission()` → delegates to VoiceCaptureService
  - [x] 2.2 Implement silence detection:
    - Monitor amplitude via periodic polling (every 100ms)
    - Detect silence when amplitude < threshold for N consecutive checks (configurable)
    - Default: amplitude < 0.05 for 3 seconds → `silenceDetected = true`
    - Silence detection does NOT auto-stop recording - only signals the UI to offer stopping
    - `simulateDelay: false` parameter for fast tests
  - [x] 2.3 Audio file management:
    - Record to temp directory: `{tempDir}/check_in_{uuid}.m4a`
    - AAC LC encoding, 44100 Hz sample rate, 128 kbps
    - Delete audio on cancel (immediately)
    - Delete audio after processing completes (NFR10: 60-second rule)
  - **Tests:** Unit tests for service (target: 12+ tests) → 17 tests

- [x] **Task 3: Check-In State Provider** (AC: #1, #2, #3, #4, #5, #6) ✅ 8 tests passing
  - [x] 3.1 Create `check_in_providers.dart`:
    - `voiceCheckInServiceProvider` - service instance (reuses `VoiceCaptureService`)
    - `voiceCheckInStateProvider` - `StateNotifierProvider<VoiceCheckInNotifier, VoiceCheckInState>`
    - Amplitude polling integrated into VoiceCheckInNotifier (100ms timer)
  - [x] 3.2 Create `VoiceCheckInNotifier` (StateNotifier):
    - `startRecording()` - check permission, start capture, begin amplitude polling + duration timer
    - `stopRecording()` - stop capture, cancel timers
    - `cancelRecording()` - stop capture, delete audio, cancel timers, reset state
    - `resetState()` - clear all state for new check-in
    - Timer: increment `recordingDuration` every 1 second
    - Amplitude polling: update `amplitude` every 100ms during recording
    - Silence detection: set `silenceDetected = true` when threshold met
  - **Tests:** Unit tests for notifier state transitions (target: 10+) → 8 tests

- [x] **Task 4: Check-In Button Widget** (AC: #1, #7) ✅ 6 tests passing
  - [x] 4.1 Create `check_in_button.dart` for home screen:
    - Large, prominent mic button (80dp) with neuromorphic styling
    - "Check In" label below button
    - Tap navigates to VoiceCheckInScreen
    - AppColors.primary (#6C63FF) accent
    - 48dp+ touch target (exceeds WCAG minimum)
    - Semantic label: "Start voice check-in"
  - **Tests:** Widget tests for rendering and tap action (target: 5+) → 6 tests

- [x] **Task 5: Voice Waveform Widget** (AC: #2, #5) ✅ 10 tests passing
  - [x] 5.1 Create `voice_waveform.dart`:
    - Visual amplitude indicator (pulsing circle with amplitude-modulated radius)
    - Responds to amplitude value (0.0-1.0) with visual intensity
    - Calm, non-frantic animation (neuromorphic design)
    - Recording duration display in MM:SS format (e.g., "1:23")
    - "I'm listening..." text during recording
    - "Silence detected — tap to finish" text when silence detected
    - Reduced motion support: static indicator when `disableAnimations`
  - [x] 5.2 Chose Option A: Pulsing circle with amplitude-modulated radius
  - **Tests:** Widget tests for visual states and amplitude response (target: 8+) → 10 tests

- [x] **Task 6: Recording Controls Widget** (AC: #3, #4, #6) ✅ 8 tests passing
  - [x] 6.1 Create `recording_controls.dart`:
    - Stop button: prominent, centered red circle
    - Cancel button: secondary action, "Cancel" text button
    - When silence detected: show "Done?" prompt with finish action
    - All buttons 48dp+ touch targets
    - Semantic labels on all controls
  - **Tests:** Widget tests for control states and actions (target: 6+) → 8 tests

- [x] **Task 7: Voice Check-In Screen** (AC: all) ✅ 12 tests passing
  - [x] 7.1 Create `voice_check_in_screen.dart`:
    - ConsumerStatefulWidget (matches guided check-in pattern)
    - Phase flow: Ready → Recording → Processing → Results
    - Dark background (AppColors.background #121212)
    - SafeArea wrapping
    - Back button (returns to home)
    - No tutorial overlay (that was onboarding-specific in Story 1.8)
  - [x] 7.2 Permission handling:
    - Check permission on first tap
    - If denied: show permission-denied UI
  - [x] 7.3 Integration with processing (mock):
    - Uses VoiceProcessingService from guided_check_in
    - Displays result using ReadinessScoreDisplay from guided_check_in
    - Deletes audio file after processing (NFR10)
  - [x] 7.4 Cancel flow:
    - Back button or Cancel cancels recording + navigates back
    - Audio file deleted on cancel
  - **Tests:** Widget tests for all phases, cancel, permission (target: 12+) → 12 tests

- [x] **Task 8: Home Screen Integration** (AC: #1) ✅ 3 tests passing
  - [x] 8.1 Home screen already navigates to `/check-in` route via AppRoutes.checkIn
  - [x] 8.2 Updated `app_router.dart`:
    - Replaced placeholder with real VoiceCheckInScreen
    - Route already guarded by auth + onboarding redirects
    - Back navigation returns to home
  - **Tests:** Navigation tests (target: 3+) → 3 tests

- [x] **Task 9: Accessibility** (AC: all) ✅ Implemented inline
  - [x] 9.1 Semantic labels: CheckInButton ("Start voice check-in"), RecordingControls ("Stop recording"), mic button ("Start recording")
  - [x] 9.2 Screen reader announcements: Phase text changes ("Ready when you are", "I'm listening...", "Analyzing...", results)
  - [x] 9.3 Focus order: natural widget tree order (check-in button → recording controls → results)
  - [x] 9.4 Reduced motion: VoiceWaveform disables amplitude animation when `disableAnimations`
  - [x] 9.5 WCAG 2.1 AA color contrast: using AppColors designed for 4.5:1+ ratio
  - [x] 9.6 Touch targets: 80dp CheckInButton, 64dp stop button, 48dp+ all text buttons
  - **Tests:** Accessibility tests included in widget tests (semantic label tests in CheckInButton, RecordingControls)

## Dev Notes

### Critical: Code Reuse from Story 1.8 (Guided Check-In)

**REUSE, DO NOT DUPLICATE** these components from `features/guided_check_in/`:

| Component | Location | How to Reuse |
|-----------|----------|-------------|
| `VoiceCaptureService` | `guided_check_in/data/voice_capture_service.dart` | Import directly, wrap in new service |
| `VoiceProcessingService` | `guided_check_in/data/voice_processing_service.dart` | Import and use mock (replaced in Stories 2.2/2.3) |
| `CheckInResult` model | `guided_check_in/domain/models/check_in_result.dart` | Import and reuse |
| `ReadinessScore` model | `guided_check_in/domain/models/readiness_score.dart` | Import and reuse |
| `ReadinessScoreDisplay` | `guided_check_in/presentation/widgets/readiness_score_display.dart` | Import for results display |
| `CoachResponseCard` | `guided_check_in/presentation/widgets/coach_response_card.dart` | Import for results display |
| `voiceCaptureServiceProvider` | `guided_check_in/providers/voice_capture_providers.dart` | Import and use |
| `voiceProcessingServiceProvider` | `guided_check_in/providers/voice_processing_providers.dart` | Import and use |

**Future refactoring note:** In a later story, these shared components should be extracted to `core/services/` or a shared `features/voice/` module. For now, import across features to avoid duplication.

### What Story 2.1 Adds NEW (not in Story 1.8)

1. **Silence detection** - amplitude monitoring with configurable threshold
2. **`check_in` feature folder** - separate from `guided_check_in` (onboarding)
3. **VoiceCheckInService** - wraps VoiceCaptureService with session management + silence detection
4. **VoiceCheckInNotifier** - StateNotifier for check-in state (replaces manual setState from guided check-in)
5. **CheckInSession** model - tracks individual check-in sessions with UUID and status
6. **Voice waveform widget** - amplitude visualization (guided check-in had simpler shadow-based visualization)
7. **Home screen integration** - check-in button on home, navigation to check-in screen

### Differences from Guided Check-In (Story 1.8)

| Aspect | Story 1.8 (Guided) | Story 2.1 (Regular) |
|--------|---------------------|---------------------|
| Context | Onboarding flow | Post-onboarding, from home screen |
| Tutorial | Yes (3-step overlay) | No |
| Permission | Explicit permission phase | Check on first tap, skip if already granted |
| Navigation | Part of onboarding guard chain | Standalone route from home |
| Result handling | Save as first check-in, mark onboarding complete | Save to check-in history (Story 3.1 scope) |
| Can repeat | Once (then onboarding complete) | Unlimited, daily use |
| State mgmt | Manual setState + GuidedCheckInState | StateNotifier + VoiceCheckInState |
| Amplitude viz | Shadow glow on mic button | Dedicated waveform/level widget |
| Silence detection | None | Yes, with configurable threshold |

### Architecture Patterns to Follow

- **Feature-first structure:** `lib/features/check_in/{data,domain/models,presentation/{screens,widgets},providers}`
- **Tests mirror:** `test/features/check_in/{data,domain/models,presentation/{screens,widgets},providers}`
- **Riverpod 2.x** (NOT 3.x): `StateNotifierProvider`, `Provider`, `FutureProvider`
- **GoRouter:** Declarative routing with redirect guards in `app_router.dart`
- **Neuromorphic design:** `AppColors` + `AppTypography` + `AppTheme` from `lib/core/theme/`
- **SharedPreferences:** `sharedPreferencesProvider` from `consent_providers.dart` (synchronous `Provider<SharedPreferences>`)

### Key Existing Code References

| File | Relevant Patterns |
|------|-------------------|
| `lib/routing/app_router.dart` | Route constants, GoRoute definitions, redirect guards |
| `lib/features/home/presentation/screens/home_screen.dart` | Home screen layout, quick action buttons |
| `lib/core/theme/app_colors.dart` | Primary (#6C63FF), background (#121212), readiness colors, tone colors |
| `lib/core/theme/app_typography.dart` | readinessScore (72px), emotionLabel (20px), bodyLarge (16px) |
| `lib/core/theme/app_theme.dart` | minTouchTarget (48dp), neuromorphicDecoration(), spacing constants |
| `lib/features/guided_check_in/data/voice_capture_service.dart` | AudioRecorder wrapper, RecordConfig (AAC LC, 44100, 128kbps) |
| `lib/features/guided_check_in/data/voice_processing_service.dart` | Mock processing, simulateDelay parameter, emotion profiles |
| `lib/features/guided_check_in/domain/models/check_in_result.dart` | Score labels, tone levels, JSON serialization |

### Processing Integration Notes

- **This story does NOT implement real voice processing.** Real edge processing = Story 2.2, cloud processing = Story 2.3.
- Use the existing mock `VoiceProcessingService` from Story 1.8 for the processing step.
- The mock returns realistic results after simulated delay (2s edge / 3s cloud, controlled by `simulateDelay` parameter).
- Processing preference read from `processingPreferenceProvider` in `consent_providers.dart`.

### Audio File Handling

- Record to temp dir: `{tempDir}/check_in_{uuid}.m4a`
- AAC LC encoding, 44100 Hz, 128 kbps (same as Story 1.8)
- Delete on cancel immediately
- Delete after processing completes (NFR10: cloud audio deleted within 60 seconds)
- `VoiceCaptureService.startRecording()` takes NO arguments (generates path internally)
- `VoiceCaptureService.stopRecording()` returns the audio file path

### UX Anti-Patterns to Avoid

- No countdown timer creating pressure
- No "I didn't catch that" interruptions
- No "hurry up" signals
- No visible max recording limit
- "Ready when you are" idle state
- "I'm listening..." during recording
- Silence detection is a gentle suggestion, not forced stop

### Testing Strategy

- **VoiceCaptureService**: Cannot unit test (requires platform channels) - mock via provider override
- **VoiceCheckInService**: Unit test silence detection logic with mock VoiceCaptureService
- **StateNotifier**: Unit test state transitions independently
- **Widgets**: Widget tests with `ProviderScope(overrides: [...])`
- **SharedPreferences**: `SharedPreferences.setMockInitialValues({})` + `SharedPreferences.getInstance()`
- **Animations**: Test with `FakeAccessibilityFeatures(disableAnimations: true)` for reduced motion
- Use `simulateDelay: false` for services with simulated delays
- Use `pump(Duration)` instead of `pumpAndSettle()` for async operations with timers

### Project Structure Notes

- New feature at `features/check_in/` (NOT `features/guided_check_in/` - that's onboarding)
- Architecture doc specifies `features/check_in/` for "Voice Analysis & Emotion Detection"
- Feature folder name: `check_in` (snake_case per conventions)
- This is the DAILY check-in feature, distinct from onboarding's guided first check-in

### Dependencies

- **No new dependencies needed** - all packages already in pubspec.yaml:
  - `record: ^6.2.0` (audio recording)
  - `flutter_riverpod: ^2.5.0` (state management)
  - `go_router: ^14.0.0` (routing)
  - `shared_preferences: ^2.2.0` (storage)
  - `path_provider: ^2.1.0` (temp directory)

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.1] - Story requirements and acceptance criteria
- [Source: _bmad-output/planning-artifacts/architecture.md#Voice Processing] - Separate edge/cloud pipelines, audio capture with `record` package
- [Source: _bmad-output/planning-artifacts/architecture.md#Feature Folder Structure] - `features/check_in/` with standard subfolders
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Experience Mechanics] - Phase 1-4 check-in UX flow
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Detailed Interaction Design] - Voice capture, processing, feedback phases
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Visual Design Foundation] - Neuromorphic dark palette, spacing, touch targets
- [Source: _bmad-output/implementation-artifacts/stories/1-8-guided-first-check-in.md] - Previous story patterns, learnings, component reuse
- [Source: moodvoice_flutter/lib/features/guided_check_in/] - Existing voice capture and processing code to reuse
- [Source: moodvoice_flutter/lib/routing/app_router.dart] - Navigation guard pattern, route constants
- [Source: moodvoice_flutter/lib/features/home/presentation/screens/home_screen.dart] - Home screen integration point

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6

### Debug Log References

- pumpAndSettle timeout fix: VoiceCheckInScreen results test needed `runAsync` + `pump` instead of `pumpAndSettle` due to CircularProgressIndicator animation

### Completion Notes List

- 84 total tests across 7 test files
- All code reuses VoiceCaptureService from guided_check_in via VoiceCaptureDelegate adapter
- VoiceProcessingService (mock) reused from guided_check_in
- ReadinessScoreDisplay widget reused from guided_check_in
- Pulsing circle chosen for amplitude visualization (Option A)
- Silence detection signals UI, does NOT auto-stop recording

### File List

**New Source Files:**
- `lib/features/check_in/domain/models/check_in_session.dart`
- `lib/features/check_in/domain/models/voice_check_in_state.dart`
- `lib/features/check_in/data/voice_check_in_service.dart`
- `lib/features/check_in/providers/check_in_providers.dart`
- `lib/features/check_in/presentation/widgets/check_in_button.dart`
- `lib/features/check_in/presentation/widgets/voice_waveform.dart`
- `lib/features/check_in/presentation/widgets/recording_controls.dart`
- `lib/features/check_in/presentation/screens/voice_check_in_screen.dart`

**Modified Files:**
- `lib/routing/app_router.dart` (replaced placeholder with VoiceCheckInScreen)

**New Test Files:**
- `test/features/check_in/domain/models/check_in_session_test.dart` (11 tests)
- `test/features/check_in/domain/models/voice_check_in_state_test.dart` (9 tests)
- `test/features/check_in/data/voice_check_in_service_test.dart` (17 tests)
- `test/features/check_in/providers/check_in_providers_test.dart` (8 tests)
- `test/features/check_in/presentation/widgets/check_in_button_test.dart` (6 tests)
- `test/features/check_in/presentation/widgets/voice_waveform_test.dart` (10 tests)
- `test/features/check_in/presentation/widgets/recording_controls_test.dart` (8 tests)
- `test/features/check_in/presentation/screens/voice_check_in_screen_test.dart` (12 tests)
- `test/features/check_in/presentation/screens/check_in_navigation_test.dart` (3 tests)

## Change Log

| Date | Change |
|------|--------|
| 2026-02-09 | Story 2.1 created with comprehensive context from Epic 2 requirements, architecture, UX spec, and Story 1.8 learnings |
| 2026-02-09 | All 9 tasks implemented: 84 tests passing, 8 new source files, 9 test files, 1 modified file |
