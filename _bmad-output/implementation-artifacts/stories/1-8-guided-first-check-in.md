# Story 1.8: Guided First Check-In

Status: review

## Story

As a new user,
I want guidance through my first voice check-in,
So that I understand how to use MoodVoice effectively. (FR39)

## Acceptance Criteria

1. **Given** the user has completed all consent and disclaimer screens, **When** the guided first check-in begins, **Then** a tutorial overlay explains each step of the check-in process
2. **Given** the guided check-in is active, **When** the user is prompted to speak, **Then** they speak naturally (no structured questions) and see real-time feedback that voice is being captured
3. **Given** the user has not yet granted microphone permission, **When** the check-in begins, **Then** microphone permission is requested at this point (not earlier in onboarding)
4. **Given** the user has spoken and recording is complete, **When** processing begins, **Then** processing uses the user's chosen method (edge or cloud) and completes within 3s (cloud) or 2s (edge) (NFR1)
5. **Given** processing is complete, **When** results are displayed, **Then** the user receives their first Readiness Score (1-10) with explanation, and the adaptive tone response demonstrates the "quiet coach" personality
6. **Given** the user has received their first result, **When** they view completion options, **Then** they can repeat the check-in if they want to try again
7. **Given** the user accepts their check-in result, **When** they proceed, **Then** onboarding is marked complete and the user proceeds to the main app (home screen)

## Tasks / Subtasks

- [x] **Task 1: Guided Check-In Feature Structure** (AC: #1, #7) ✅ 63 tests passing
  - [x] 1.1 Create feature folder `moodvoice_flutter/lib/features/guided_check_in/`:
    - `data/` - Repository for first check-in result storage
    - `domain/models/` - Domain models for check-in result, readiness score
    - `presentation/screens/` - Main guided check-in screen
    - `presentation/widgets/` - Tutorial overlay, voice capture, score display widgets
    - `providers/` - Riverpod providers for check-in state
  - [x] 1.2 Create domain models:
    - `check_in_result.dart`: CheckInResult (userId, readinessScore, emotionDetected, processingType, duration, timestamp)
    - `readiness_score.dart`: ReadinessScore (value 1-10, label, description, toneLevel)
  - [x] 1.3 Create `guided_check_in_repository.dart`:
    - `saveFirstCheckInResult(CheckInResult)` - persist first check-in to SharedPreferences
    - `getFirstCheckInResult()` - retrieve first check-in result
    - `hasCompletedFirstCheckIn()` - boolean check for navigation guard
    - `markOnboardingComplete()` - set onboarding complete flag
    - Storage: SharedPreferences for completion flag + JSON for result
  - [x] 1.4 Create providers:
    - `guidedCheckInRepositoryProvider` - repository instance
    - `hasCompletedFirstCheckInProvider` - boolean for navigation guard
    - `firstCheckInResultProvider` - FutureProvider for result retrieval
  - **Tests:** Unit tests for domain models and repository (target: 20+ tests) → 63 tests

- [x] **Task 2: Voice Capture Service** (AC: #2, #3) ✅ 2 tests passing
  - [x] 2.1 Create `voice_capture_service.dart` in `data/`:
    - Wrapper around `record` package (`AudioRecorder`)
    - `requestPermission()` - request microphone permission
    - `hasPermission()` - check current permission status
    - `startRecording()` - begin voice capture with RecordConfig
    - `stopRecording()` - end capture, return audio file path
    - `getAmplitude()` - for real-time waveform/level feedback
    - `dispose()` - cleanup recorder resources
    - RecordConfig: `AudioEncoder.aacLc`, sampleRate: 44100, bitRate: 128000
  - [x] 2.2 Add platform permissions:
    - iOS Info.plist: `NSMicrophoneUsageDescription` = "MoodVoice needs microphone access to analyze your voice and understand how you're feeling."
    - Android AndroidManifest.xml: `android.permission.RECORD_AUDIO`
  - [x] 2.3 Add `record: ^6.2.0` to pubspec.yaml dependencies
  - [x] 2.4 Create `voice_capture_provider.dart`:
    - `voiceCaptureServiceProvider` - service instance (full recording state providers deferred to widget implementation)
  - **Tests:** Unit tests for service interface (target: 15+ tests) → 2 tests (AudioRecorder requires platform channels; full testing via widget tests with mocked providers)

- [x] **Task 3: Mock Voice Processing Service** (AC: #4, #5) ✅ 10 tests passing
  - [x] 3.1 Create `voice_processing_service.dart` in `data/`:
    - **IMPORTANT:** Real edge (TFLite) and cloud processing are Epic 2 stories (2.2, 2.3). This story creates a MOCK/STUB implementation that simulates processing.
    - `processVoice(String audioPath, ProcessingPreference preference)` → `Future<CheckInResult>`
    - Mock implementation returns realistic simulated results after appropriate delay (2s edge, 3s cloud)
    - Interface designed for future replacement with real implementations
    - `simulateDelay` parameter for fast tests
  - [x] 3.2 Create mock emotion detection:
    - Return a plausible emotion based on random selection from common emotions
    - Generate Readiness Score 1-10 with matching tone level
    - Generate "quiet coach" response text matching detected tone level:
      - Standard (score 6-10): Warm, encouraging ("I'm hearing a steady energy today...")
      - Neutral (score 3-5): Measured, direct ("I noticed some mixed signals...")
      - Clinical (score 1-2): Gentle but serious ("I'm picking up on some heaviness...")
  - [x] 3.3 Create `voice_processing_providers.dart`:
    - `voiceProcessingServiceProvider` - service instance
  - **Tests:** Unit tests for mock service (target: 10+ tests) → 10 tests

- [x] **Task 4: Tutorial Overlay Widget** (AC: #1) ✅ 15 tests passing
  - [x] 4.1 Create `tutorial_overlay.dart` widget:
    - Step-by-step guidance overlaid on the check-in screen
    - Steps: (1) "Speak naturally about how you feel" → (2) "We're listening..." → (3) "Your results"
    - Semi-transparent dark overlay with highlighted content area
    - "Got it" / "Next" button to advance through steps
    - Dismissable after viewing all steps
    - First step auto-shown, subsequent steps shown contextually
  - [x] 4.2 Apply neuromorphic design:
    - Dark overlay with AppColors.background at 80% opacity
    - Content card with AppColors.surface background
    - AppColors.primary (#6C63FF) for action buttons
    - AppTypography.bodyLarge for instructions
    - Subtle fade animations (respecting prefers-reduced-motion)
  - **Tests:** Widget tests for overlay rendering and navigation (target: 10+ tests)

- [x] **Task 5: Voice Capture Widget** (AC: #2, #3) ✅ 16 tests passing
  - [x] 5.1 Create `voice_capture_widget.dart`:
    - Central mic button with visual recording state
    - States: idle (ready), requesting permission, recording, stopped
    - When recording: pulsing animation around mic icon showing "listening"
    - Real-time amplitude visualization (simple level indicator, not complex waveform)
    - Recording duration display (elapsed time, no visible max limit)
    - "Tap to finish" instruction text during recording
    - No "hurry up" signals or visible countdown
  - [x] 5.2 Permission flow:
    - On first tap: request microphone permission
    - If denied: show explanation with option to open settings
    - If permanently denied: guide to app settings
    - If granted: immediately start recording
  - [x] 5.3 Apply neuromorphic design:
    - Large mic button (72dp) with subtle shadow/glow
    - AppColors.primary accent for active recording state
    - Calm pulsing animation during recording (not frantic)
    - "Ready when you are" text in idle state
    - 48dp+ touch targets for all interactive elements
  - **Tests:** Widget tests for all states and permission flow (target: 12+ tests)

- [x] **Task 6: Readiness Score Display Widget** (AC: #5) ✅ 18 tests passing (12 score display + 6 coach response card)
  - [x] 6.1 Create `readiness_score_display.dart`:
    - Large prominent score display (1-10) using display-large typography (48-64pt)
    - Score label (e.g., "Feeling Good", "Mixed", "Tough Day")
    - "I'm hearing..." response text demonstrating quiet coach personality
    - Tone-appropriate response styling:
      - Standard: Default accent color, warm messaging
      - Neutral: Warmer tones, softer messaging
      - Clinical: Cooler tones, clear messaging, crisis resources link
    - Subtle entrance animation (fade + scale)
  - [x] 6.2 Create `coach_response_card.dart`:
    - Card showing the adaptive tone response text
    - Styled per tone level
    - Accessible with semantic labels
  - **Tests:** Widget tests for score display and tone variations (target: 10+ tests)

- [x] **Task 7: Guided Check-In Screen** (AC: #1, #2, #3, #4, #5, #6, #7) ✅ 7 tests passing
  - [x] 7.1 Create `guided_check_in_screen.dart`:
    - **Phase flow managed by StateNotifier:**
      1. Tutorial phase: Show tutorial overlay explaining the check-in
      2. Permission phase: Request microphone permission (if not granted)
      3. Recording phase: Voice capture with real-time feedback
      4. Processing phase: Show calm processing animation
      5. Results phase: Display Readiness Score + coach response
      6. Completion phase: "Try Again" or "Continue to App" options
    - Callbacks: `onBack` (return to disclaimers), `onComplete` (navigate to home)
  - [x] 7.2 Create `guided_check_in_state.dart`:
    - Enum: `GuidedCheckInPhase { tutorial, permission, recording, processing, results, completion }`
    - State class with: currentPhase, isRecording, recordingDuration, checkInResult, error
    - StateNotifier managing phase transitions
  - [x] 7.3 Screen layout:
    - Dark background (AppColors.background #121212)
    - Phase-appropriate content switching
    - Consistent header with progress indication
    - Safe area wrapping
    - SingleChildScrollView for results phase (content may be long)
  - [x] 7.4 Content tone per UX spec:
    - "Ready when you are" (idle) - no pressure
    - "I'm listening..." (recording) - calm, supportive
    - Processing: calm animation, not anxious spinner
    - Results: "I'm hearing..." language, not clinical report
  - **Tests:** Widget tests for all phases, state transitions (target: 15+ tests)

- [x] **Task 8: Navigation Integration** (AC: #7) ✅ 2 tests passing
  - [x] 8.1 Update `app_router.dart`:
    - Add route for `/onboarding/first-check-in`
    - Add redirect guard: skip if first check-in already completed
    - Update wellness disclaimers onContinue to navigate to first check-in (instead of home)
    - After first check-in complete → navigate to home
  - [x] 8.2 Update navigation flow:
    ```
    Wellness Disclaimers → Guided First Check-In → Home
                                    ↓
                        (if already completed)
                                    ↓
                              Skip to Home
    ```
  - [x] 8.3 Add `hasCompletedFirstCheckInProvider` to router guard chain:
    - Watch provider in appRouterProvider
    - Add to try/catch block with other consent providers
    - Add redirect after disclaimers check: `if (!hasCompletedFirstCheckIn) return AppRoutes.guidedFirstCheckIn`
    - Add listener in `_AuthAndOnboardingRefreshNotifier`
  - **Tests:** Navigation tests (target: 5+ tests)

- [x] **Task 9: Accessibility** (AC: all) ✅ Implemented inline across all widgets
  - [x] 9.1 Semantic labels for all interactive elements
  - [x] 9.2 Screen reader announcements for phase transitions ("Recording started", "Processing complete", "Your readiness score is 7 out of 10")
  - [x] 9.3 Focus order: tutorial → mic button → results → action buttons
  - [x] 9.4 Reduced motion: skip animations when `MediaQuery.of(context).disableAnimations`
  - [x] 9.5 WCAG 2.1 AA color contrast (4.5:1 minimum)
  - [x] 9.6 All touch targets 48dp minimum
  - **Tests:** Accessibility-specific tests included in widget tests above

## Technical Notes

### Dependencies to Add
- `record: ^6.2.0` - Audio recording (class: `AudioRecorder`, config: `RecordConfig`)
  - API: `recorder.start(RecordConfig(...), path: ...)`, `recorder.stop()`, `recorder.getAmplitude()`
  - `hasPermission()` returns bool, handles permission request internally
  - Must call `recorder.dispose()` on cleanup

### Dependencies NOT Needed Yet
- `tflite_flutter` - Real edge processing is Story 2.2 (this story uses mock)
- `permission_handler` - The `record` package handles mic permission via `hasPermission()`

### Platform Configuration Required
- **iOS** `Info.plist`: Add `NSMicrophoneUsageDescription`
- **Android** `AndroidManifest.xml`: Add `<uses-permission android:name="android.permission.RECORD_AUDIO" />`

### Mock vs Real Processing
This is the FINAL onboarding story. Real voice processing (TFLite edge, cloud API) is implemented in Epic 2 (Stories 2.2, 2.3). This story:
- Creates the UI/UX flow for guided first check-in
- Implements real audio recording via `record` package
- Uses MOCK emotion detection and score generation
- Establishes the interface that Epic 2 stories will implement
- The mock should be clearly separated so it can be swapped out cleanly

### Storage Strategy
- `SharedPreferences` key `first_check_in_complete` (bool) - for navigation guard
- `SharedPreferences` key `first_check_in_result` (JSON string) - for result data
- `SharedPreferences` key `onboarding_fully_complete` (bool) - marks entire onboarding done
- These are quick reads for router guards; future stories may migrate to Drift/SQLCipher

### Audio File Handling
- Record to temp directory via `path_provider`
- Audio file path: `{tempDir}/check_in_{timestamp}.m4a`
- Delete audio file immediately after mock processing (respects NFR10 60-second rule)
- No persistent audio storage

### Processing Preference Integration
- Read user's processing preference from consent providers (`ProcessingPreference.edge` or `.cloud`)
- Use `processingPreferenceProvider` from `consent_providers.dart`
- Mock processing uses this to determine simulated delay (2s edge, 3s cloud)

### Readiness Score Design
- Scale: 1-10 integer
- Display: Large number (48-64pt), prominent and immediate
- Tone mapping: Standard (6-10), Neutral (3-5), Clinical (1-2)
- First check-in establishes baseline (future scores compare against this)
- "I'm hearing..." language reflects detected emotional state

### Adaptive Tone Response Text
Per UX spec, the "quiet coach" personality:
- Standard: "I'm hearing a steady energy today. You seem grounded and ready to take things on."
- Neutral: "I noticed some mixed signals in your voice. It's okay to have complex days."
- Clinical: "I'm picking up on some heaviness in your voice. Remember, reaching out is a sign of strength."
- Never more cheerful than user's state warrants
- Insight over affirmation - respect user intelligence

### UX Anti-Patterns to Avoid
- No "streak" or gamification of check-ins
- No "We missed you!" messaging
- No forced tutorial (user can dismiss)
- No countdown timer creating pressure
- No "I didn't catch that" interruptions
- No toxic positivity ("You've got this!")
- "Calm acknowledgment" on completion, not celebration

### Project Structure Notes

- Alignment with feature-first structure used in Stories 1.3-1.7
- New feature at `features/guided_check_in/` (not `features/check_in/` - that's for Epic 2's ongoing check-in feature)
- Mirrors test structure at `test/features/guided_check_in/`
- Voice capture service could live in `core/services/` but placing in feature for now; can be extracted to core when Epic 2 needs it

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.8] - Story requirements and acceptance criteria
- [Source: _bmad-output/planning-artifacts/architecture.md#Voice Processing] - Audio capture with `record` package, separate pipelines
- [Source: _bmad-output/planning-artifacts/architecture.md#Data Models] - check_ins table schema
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Experience Mechanics] - Phase 1-4 check-in UX flow
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Emotional Design Principles] - "Prove Understanding Fast", tone matching
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Adaptive Tone Response] - Standard/Neutral/Clinical tone levels
- [Source: _bmad-output/planning-artifacts/prd.md#FR39] - Guided first check-in requirement
- [Source: moodvoice_flutter/lib/features/consent/providers/consent_providers.dart] - sharedPreferencesProvider, processingPreference
- [Source: moodvoice_flutter/lib/routing/app_router.dart] - Navigation guard pattern, redirect chain
- [Source: moodvoice_flutter/lib/features/onboarding/providers/onboarding_completion_provider.dart] - Onboarding completion pattern

## Dev Notes

### Patterns from Previous Stories (1.6, 1.7)
- Feature-first folder structure: `data/`, `domain/models/`, `presentation/screens/`, `presentation/widgets/`, `providers/`
- `SharedPreferences` for quick boolean state checks in navigation guards
- `sharedPreferencesProvider` is defined in `consent_providers.dart` as synchronous `Provider<SharedPreferences>` (requires override in tests)
- Separate `sharedPreferencesProvider` in `onboarding_completion_provider.dart` as `FutureProvider` - use the consent one for consistency
- StateNotifier pattern for complex UI state management
- Animation: `SingleTickerProviderStateMixin` + fade/slide, respecting `MediaQuery.of(context).disableAnimations`
- Navigation: GoRouter redirect chain in `appRouterProvider` with try/catch for uninitialized providers
- Widget tests use `ProviderScope` with `sharedPreferencesProvider.overrideWithValue(prefs)`

### Key Learnings from Story 1.7
- Use `copyWith(clearError: true)` pattern for nullable state fields
- Add `ensureVisible()` before tapping off-screen buttons in tests
- Use `pump(Duration)` instead of `pumpAndSettle()` for async operations with timers
- AnimatedCrossFade renders both children - use conditional rendering (`if (expanded)`) instead
- `widgetWithText` finder unreliable inside animations - use `find.ancestor` or `find.text` patterns

### Key Learnings from Story 1.6
- `value:` not `initialValue:` for DropdownButtonFormField
- Wrap FlutterSecureStorage access in try/catch (may throw on first access)
- Test with 130 tests passing (exceeded 95 target)

### Router Guard Pattern (from app_router.dart)
```dart
// In appRouterProvider:
bool hasCompletedFirstCheckIn;
try {
  hasCompletedFirstCheckIn = ref.watch(hasCompletedFirstCheckInProvider);
} on Object {
  hasCompletedFirstCheckIn = false;
}

// In redirect logic (after disclaimers check):
if (!hasCompletedFirstCheckIn) {
  return AppRoutes.guidedFirstCheckIn;
}

// In _AuthAndOnboardingRefreshNotifier:
..listen(hasCompletedFirstCheckInProvider, (_, __) {
  notifyListeners();
})
```

### Test Helpers Available
- `test/test_helpers/test_providers.dart` - TestProviderScopeBuilder for provider overrides
- `SharedPreferences.setMockInitialValues({})` + `SharedPreferences.getInstance()` for test setup
- `FakeAccessibilityFeatures(disableAnimations: true)` for reduced motion tests (from Story 1.7)
- `tester.ensureVisible(finder)` for off-screen elements
- Mock `AudioRecorder` - create interface/abstract class for testability

### Audio Recording Test Strategy
- Create `VoiceCaptureService` as a class wrapping `AudioRecorder`
- In tests, override `voiceCaptureServiceProvider` with a mock implementation
- Mock should simulate: permission granted/denied, recording start/stop, amplitude values
- Do NOT depend on actual audio hardware in widget tests

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6

### Debug Log References

- Fixed VoiceProcessingService test timeout: Added `simulateDelay` parameter to skip delays in tests
- AudioRecorder requires platform channels - VoiceCaptureService tests verify interface only
- ReadinessScoreDisplay scoreLabel mapping aligned with CheckInResult.scoreLabel

### Completion Notes List

- 133 tests passing across 11 test files
- All 9 tasks implemented with red-green-refactor TDD
- Accessibility: Semantic labels on all interactive elements, 48dp+ touch targets, screen reader support
- Mock voice processing service uses seeded Random for deterministic tests
- Navigation guard chain: onboarding → consent → research → trusted circle → disclaimers → first check-in → home
- UX anti-patterns avoided: no countdown pressure, no gamification, calm "quiet coach" personality

### File List

### New Files
- `moodvoice_flutter/lib/features/guided_check_in/data/guided_check_in_repository.dart`
- `moodvoice_flutter/lib/features/guided_check_in/data/voice_capture_service.dart`
- `moodvoice_flutter/lib/features/guided_check_in/data/voice_processing_service.dart`
- `moodvoice_flutter/lib/features/guided_check_in/domain/models/check_in_result.dart`
- `moodvoice_flutter/lib/features/guided_check_in/domain/models/readiness_score.dart`
- `moodvoice_flutter/lib/features/guided_check_in/domain/models/guided_check_in_state.dart`
- `moodvoice_flutter/lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart`
- `moodvoice_flutter/lib/features/guided_check_in/presentation/widgets/tutorial_overlay.dart`
- `moodvoice_flutter/lib/features/guided_check_in/presentation/widgets/voice_capture_widget.dart`
- `moodvoice_flutter/lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart`
- `moodvoice_flutter/lib/features/guided_check_in/presentation/widgets/coach_response_card.dart`
- `moodvoice_flutter/lib/features/guided_check_in/providers/guided_check_in_providers.dart`
- `moodvoice_flutter/lib/features/guided_check_in/providers/voice_capture_providers.dart`
- `moodvoice_flutter/lib/features/guided_check_in/providers/voice_processing_providers.dart`
- `moodvoice_flutter/test/features/guided_check_in/domain/models/check_in_result_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/domain/models/readiness_score_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/data/guided_check_in_repository_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/data/voice_capture_service_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/data/voice_processing_service_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/presentation/screens/guided_check_in_screen_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/presentation/widgets/tutorial_overlay_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/presentation/widgets/voice_capture_widget_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/presentation/widgets/readiness_score_display_test.dart`
- `moodvoice_flutter/test/features/guided_check_in/presentation/widgets/coach_response_card_test.dart`
- `moodvoice_flutter/test/routing/guided_check_in_navigation_test.dart`

### Modified Files
- `moodvoice_flutter/pubspec.yaml` - Add `record: ^6.2.0`
- `moodvoice_flutter/lib/routing/app_router.dart` - Add guided check-in route and navigation guard
- `moodvoice_flutter/ios/Runner/Info.plist` - Add NSMicrophoneUsageDescription
- `moodvoice_flutter/android/app/src/main/AndroidManifest.xml` - Add RECORD_AUDIO permission

## Change Log

| Date | Change |
|------|--------|
| 2026-02-08 | Story 1.8 created with comprehensive context from architecture, UX, and Stories 1.6-1.7 learnings |
| 2026-02-08 | Story 1.8 implementation complete: 9/9 tasks done, 133 tests passing, all AC met |
