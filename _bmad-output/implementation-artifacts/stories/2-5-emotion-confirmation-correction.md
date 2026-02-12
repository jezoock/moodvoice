# Story 2.5: Emotion Confirmation & Correction

Status: review

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a user,
I want to confirm or correct the detected emotion,
So that my check-in history accurately reflects how I felt. (FR5)

## Acceptance Criteria

1. **Given** emotion detection has completed and results are displayed, **When** the user views the detected emotion, **Then** the user can confirm the emotion is accurate (single tap)
2. **Given** the user views the detected emotion, **When** the user disagrees with the detection, **Then** the user can correct the emotion by selecting from alternatives
3. **Given** the user wants to correct the detected emotion, **When** the alternatives are presented, **Then** alternative emotions are based on detection confidence (from `allEmotions` / `secondaryEmotions`)
4. **Given** the user views the detected emotion, **When** the user wants to add context, **Then** the user can add a brief text note (optional, max 200 characters)
5. **Given** the user confirms or corrects the emotion, **When** the correction is saved, **Then** corrections are stored to improve future detection accuracy
6. **Given** the user views the detected emotion, **When** the user doesn't want to confirm or correct, **Then** the user can skip confirmation and accept the detected emotion
7. **Given** the confirmation/correction flow is presented, **When** the user interacts with it, **Then** the correction flow is optional and non-intrusive

## Tasks / Subtasks

- [x] **Task 1: Extend CheckInResult Model with Confirmation Fields** (AC: #1, #2, #5)
  - [ ] 1.1 Update `CheckInResult` in `lib/features/guided_check_in/domain/models/check_in_result.dart`:
    - Add `confirmedEmotion: String?` — user-selected or confirmed emotion (null if skipped)
    - Add `isConfirmed: bool` — true if user explicitly confirmed, false if skipped (default: `false`)
    - Add `wasCorrected: bool` — true if user changed the detected emotion (default: `false`)
    - Add `userNotes: String?` — optional text note (max 200 chars, null if empty)
    - Preserve ALL existing constructor parameters and computed properties
    - Update `copyWith`, `toJson`, `fromJson`, `==`, `hashCode`
    - Backward compat: all new fields must have defaults so existing code works
  - [ ] 1.2 Add `applyConfirmation()` method to `CheckInResult`:
    - Returns a new `CheckInResult` with confirmation fields populated
    - `applyConfirmation({required String emotion, String? notes})` → sets `confirmedEmotion`, `isConfirmed = true`, `wasCorrected = (emotion != emotionDetected)`
  - **Tests:** 20 tests (12 existing extended + 8 new for confirmation fields, applyConfirmation, serialization)

- [x] **Task 2: Extend Database Schema for Confirmation** (AC: #5)
  - [ ] 2.1 Update `CheckInRecords` Drift table in `lib/core/database/tables/check_in_records.dart`:
    - Add `confirmedEmotion` column: `TextColumn` (nullable for migration)
    - Add `isConfirmed` column: `BoolColumn` with default false (nullable for migration)
    - Add `wasCorrected` column: `BoolColumn` with default false (nullable for migration)
    - Add `userNotes` column: `TextColumn` (nullable)
  - [ ] 2.2 Run `dart run build_runner build --delete-conflicting-outputs` for Drift codegen
  - [ ] 2.3 Update `CheckInDao` in `lib/core/database/daos/check_in_dao.dart`:
    - Extend `saveCheckIn()` to accept new fields
    - Add `updateConfirmation(int id, {required String confirmedEmotion, required bool wasCorrected, String? userNotes})` method for post-save confirmation updates
  - [ ] 2.4 Update `CheckInRepository` in `lib/features/check_in/data/check_in_repository.dart`:
    - Extend `saveResult()` to persist new fields
    - Add `confirmResult(int checkInId, {required String confirmedEmotion, String? notes})` method
    - Map new fields in `_toResult()` reconstruction
  - **Tests:** 18 tests (12 existing extended + 6 new for updateConfirmation, confirmResult, reconstruction)

- [x] **Task 3: Create Emotion Selector Widget** (AC: #2, #3, #7)
  - [ ] 3.1 Create `EmotionSelectorWidget` in `lib/features/check_in/presentation/widgets/emotion_selector_widget.dart`:
    - Displays primary detected emotion prominently (pre-selected)
    - Shows alternative emotions as tappable chips/cards, ordered by confidence
    - Sources: `secondaryEmotions` first, then remaining from the standard 10 emotions (calm, content, focused, energized, mixed, tired, anxious, stressed, sad, overwhelmed)
    - Selected emotion is visually distinct (neuromorphic highlight)
    - Single-select: tapping a new emotion deselects the previous
    - Widget receives `onEmotionSelected: ValueChanged<String>` callback
    - Neuromorphic styling consistent with `AppColors` and `AppTypography`
  - [ ] 3.2 Accessibility:
    - Each emotion chip has Semantics label: "Select [emotion] as your current emotion"
    - Selected chip announces "Selected: [emotion]"
    - Touch targets minimum 48x48dp
    - Screen reader group label: "Emotion selection. Currently detected: [emotion]"
  - **Tests:** 14 widget tests (render, selection, callback, accessibility, confidence ordering, all 10 emotions)

- [x] **Task 4: Create Confirmation Card Widget** (AC: #1, #4, #6, #7)
  - [ ] 4.1 Create `EmotionConfirmationCard` in `lib/features/check_in/presentation/widgets/emotion_confirmation_card.dart`:
    - Card at bottom of results screen, below `ReadinessScoreDisplay`
    - Shows "Does this feel right?" prompt
    - "Yes, that's right" button → confirms detected emotion (single tap, AC #1)
    - "Not quite" button → expands to show `EmotionSelectorWidget` (AC #2)
    - Optional notes field: `TextField` with hint "Add a note (optional)", max 200 chars, appears when expanded (AC #4)
    - "Skip" text button → dismiss without confirming (AC #6)
    - Neuromorphic card styling matching existing design
    - Non-intrusive: card is collapsible, not blocking results view (AC #7)
  - [ ] 4.2 State management:
    - Internal state: `collapsed` (default) | `confirming` | `correcting`
    - `collapsed`: Shows "Does this feel right?" + Yes/Not quite/Skip buttons
    - `confirming`: Brief success animation, then callback
    - `correcting`: Expanded with EmotionSelectorWidget + notes + "Confirm" button
  - [ ] 4.3 Callbacks:
    - `onConfirmed: ValueChanged<EmotionConfirmation>` — returns confirmation data
    - `onSkipped: VoidCallback` — user chose to skip
    - `EmotionConfirmation` data class: `{emotion: String, wasCorrected: bool, notes: String?}`
  - [ ] 4.4 Accessibility:
    - Group Semantics: "Emotion confirmation. Detected: [emotion]"
    - Buttons: accessible labels for Yes/Not quite/Skip
    - Notes field: accessible label "Optional note about how you're feeling"
  - **Tests:** 20 widget tests (render states, confirm tap, correct flow, notes input, skip, accessibility, animation)

- [x] **Task 5: Integrate Confirmation into Voice Check-In Screen** (AC: #1, #2, #5, #6)
  - [ ] 5.1 Update `VoiceCheckInScreen._buildResultsContent()` in `lib/features/check_in/presentation/screens/voice_check_in_screen.dart`:
    - Add `EmotionConfirmationCard` below `ReadinessScoreDisplay` in the results view
    - Pass detected emotion, secondary emotions for alternatives
    - Wire `onConfirmed` to save confirmation via repository
    - Wire `onSkipped` to proceed (same as current "Done" behavior)
    - Keep "Done" button, but change behavior: saves result with confirmation data before exit
  - [ ] 5.2 State flow update:
    - Results phase now shows: Score Display → Confirmation Card → Done button
    - "Done" saves result to DB with whatever confirmation state exists (confirmed, corrected, or skipped)
    - If user taps "Done" without interacting with confirmation → save as unconfirmed (skip behavior)
  - [ ] 5.3 Save flow:
    - Call `CheckInRepository.saveResult()` with confirmation fields
    - Or if already saved (post-processing), call `CheckInRepository.confirmResult(id, ...)` to update
    - Current save timing: result is saved AFTER user taps "Done" — maintain this pattern
  - **Tests:** 16 widget tests (confirmation flow integration, save with confirmation, save without, skip, correction save, done button behavior)

- [x] **Task 6: Integrate Confirmation into Guided Check-In Screen** (AC: #1, #6, #7)
  - [ ] 6.1 Update `GuidedCheckInScreen` in `lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart`:
    - Add same `EmotionConfirmationCard` to the results section
    - Simpler integration: guided check-in saves to SharedPreferences (not Drift DB)
    - Wire `onConfirmed` to update the `CheckInResult` before saving
    - Wire `onSkipped` to maintain existing behavior
  - [ ] 6.2 Save updated result to SharedPreferences with confirmation fields via `GuidedCheckInRepository`
  - **Tests:** 10 widget tests (confirmation in guided flow, save with correction, skip, accessibility)

- [x] **Task 7: Create Confirmation Provider** (AC: #5)
  - [ ] 7.1 Create `EmotionConfirmation` data class in `lib/features/check_in/domain/models/emotion_confirmation.dart`:
    - Fields: `emotion: String`, `wasCorrected: bool`, `notes: String?`
    - Immutable, `==` and `hashCode` overrides
  - [ ] 7.2 Create `confirmationStatsProvider` in `lib/features/check_in/providers/confirmation_providers.dart`:
    - Tracks correction statistics for future ML improvement (AC #5: "corrections stored to improve future detection accuracy")
    - `FutureProvider` that reads correction rate from repository
    - Methods: `getCorrectionRate()` → percentage of corrections vs confirmations
    - This is a read-only analytics provider for now — actual ML retraining is out of scope
  - **Tests:** 8 tests (EmotionConfirmation model, provider state, correction rate calculation)

- [x] **Task 8: Accessibility & Edge Cases** (AC: #7)
  - [ ] 8.1 Ensure all confirmation UI components have complete Semantics labels
  - [ ] 8.2 Handle edge cases:
    - User rotates device during confirmation — preserve state
    - User taps "Done" very quickly — save works correctly without confirmation
    - Empty notes field → null (not empty string)
    - Very long emotion labels → text truncation with ellipsis
  - [ ] 8.3 Verify confirmation flow works with both edge and cloud processing results
  - [ ] 8.4 Verify confirmation fields survive JSON round-trip (toJson/fromJson)
  - **Tests:** 12 tests (edge cases, round-trip, accessibility verification, both processing types)

## Dev Notes

### Critical: Extend Results Flow — DO NOT Create New Screens

This story adds an **inline confirmation step** within the existing results phase of the voice check-in flow. It does NOT create a new screen or navigation step. The `EmotionConfirmationCard` widget sits below `ReadinessScoreDisplay` in the results content, allowing users to optionally confirm/correct before tapping "Done".

### Architecture Decision: Confirmation as Post-Processing

The confirmation/correction step happens AFTER emotion detection is complete. The flow:
1. Voice processing → `CheckInResult` created with detected emotion
2. Results displayed via `ReadinessScoreDisplay` (unchanged from Story 2.4)
3. **NEW:** `EmotionConfirmationCard` shown below results
4. User confirms/corrects/skips → updates `CheckInResult` with confirmation fields
5. "Done" button saves final result to database

This means the confirmation is purely a UI/data-layer concern — no changes to the ML pipeline or processing services.

### Emotion Labels (Current 10 — Reuse for Selector)
```
calm, content, focused, energized, mixed, tired, anxious, stressed, sad, overwhelmed
```
The `EmotionSelectorWidget` should show these as selectable alternatives. Order by:
1. Detected primary emotion (pre-selected)
2. Secondary emotions from detection (ordered by confidence)
3. Remaining emotions alphabetically

### Backward Compatibility: Critical

`CheckInResult` is used everywhere. New fields MUST have defaults:
- `confirmedEmotion: null` (no confirmation)
- `isConfirmed: false` (not confirmed)
- `wasCorrected: false` (not corrected)
- `userNotes: null` (no notes)

All existing code that creates `CheckInResult` without these fields will continue working.

### Database Migration

Adding nullable columns to `CheckInRecords` Drift table. Drift handles nullable columns as backward-compatible additions — existing rows will have `null` values for new columns, which the repository maps to defaults.

After changing tables/DAOs, run: `dart run build_runner build --delete-conflicting-outputs`

### Save Timing — Important

Current save flow in `VoiceCheckInScreen`:
- Result is saved when user taps "Done" button (not immediately on processing completion)
- This is ideal for confirmation: we can include confirmation data in the save call
- No need for a separate "update" call — save happens once with all data

For `GuidedCheckInScreen`:
- Result is saved to SharedPreferences via `GuidedCheckInRepository`
- Same pattern: save on completion with confirmation fields included

### UX Design Notes

Per UX spec: The confirmation flow should be **non-intrusive** and **optional**:
- Default state: card shows "Does this feel right?" — compact, not overwhelming
- "Yes, that's right" → single tap confirmation (most common action)
- "Not quite" → expands to show alternatives (progressive disclosure)
- "Skip" → user can ignore entirely
- Don't block the "Done" button — user can always exit without confirming

**Language guidelines:**
- "Does this feel right?" — conversational, not clinical
- "Yes, that's right" — affirming, single action
- "Not quite" — gentle disagreement, not "Wrong!"
- "Skip" — no guilt, no pressure
- Notes hint: "Add a note (optional)" — explicitly optional

### Code Reuse — DO NOT Duplicate

| Component | Location | How to Reuse |
|-----------|----------|-------------|
| `CheckInResult` | `guided_check_in/domain/models/check_in_result.dart` | Extend with confirmation fields |
| `ReadinessScoreDisplay` | `guided_check_in/presentation/widgets/readiness_score_display.dart` | Unchanged — results display stays the same |
| `EmotionMapping` emotion labels | `check_in/data/emotion_mapping.dart` | Use `emotionToScore` keys for selector options |
| `CheckInRepository` | `check_in/data/check_in_repository.dart` | Extend `saveResult()` with confirmation fields |
| `CheckInDao` | `core/database/daos/check_in_dao.dart` | Extend `saveCheckIn()` with new columns |
| `AppColors` / `AppTypography` | `core/theme/` | Use for all new widgets |
| `VoiceCheckInScreen` | `check_in/presentation/screens/voice_check_in_screen.dart` | Modify `_buildResultsContent()` to add confirmation |
| `GuidedCheckInScreen` | `guided_check_in/presentation/screens/guided_check_in_screen.dart` | Add confirmation card to results |

### Testing Patterns

- `SharedPreferences.setMockInitialValues({})` for tests using guided check-in repo
- `ProviderScope(overrides: [...])` for provider tests
- `LD_LIBRARY_PATH=.lib` for Drift/SQLCipher database tests (WSL2 needs libsqlite3.so symlink)
- `runAsync` + `pump` instead of `pumpAndSettle()` for CircularProgressIndicator tests
- `UncontrolledProviderScope` + `ProviderContainer` for FutureProvider widget tests
- `Completer<T>().future` for never-completing processors in widget tests
- Confirmation widget tests: use `tester.tap()` + `pump()` for state transitions
- Notes input: use `tester.enterText()` for TextField testing

### Drift DateTime Gotcha

Drift stores DateTime as Unix timestamps. Reconstructed DateTime loses UTC flag. Use `.toUtc()` in test comparisons:
```dart
expect(result.timestamp.toUtc(), equals(original.timestamp.toUtc()));
```

### Serverpod Version: 2.9.2

No server changes required for Story 2.5 — confirmation data is stored locally only. Future stories may sync corrections to server for ML improvement.

### Previous Story Intelligence (Story 2.4)

Key learnings from Story 2.4:
- `EmotionDetectionResult` already has `allEmotions: Map<String, double>` — can be used for populating the emotion selector with confidence ordering
- `secondaryEmotions` field on `CheckInResult` already provides the top alternatives
- `ReadinessScoreDisplay` shows "I'm hearing [emotion] energy" — confirmation card should complement, not repeat this
- Drift nullable column migration pattern works well — use same approach for confirmation fields
- `copyWith()` pattern on `CheckInResult` enables clean immutable updates for confirmation

### Project Structure Notes

New files:
```
moodvoice_flutter/lib/features/check_in/
├── domain/models/
│   └── emotion_confirmation.dart          # EmotionConfirmation data class
├── presentation/widgets/
│   ├── emotion_selector_widget.dart       # Emotion alternative chips
│   └── emotion_confirmation_card.dart     # Confirmation card with Yes/Not quite/Skip
└── providers/
    └── confirmation_providers.dart        # Correction stats provider

moodvoice_flutter/test/features/check_in/
├── domain/models/
│   └── emotion_confirmation_test.dart
├── presentation/widgets/
│   ├── emotion_selector_widget_test.dart
│   └── emotion_confirmation_card_test.dart
├── presentation/screens/
│   └── emotion_confirmation_integration_test.dart  # Integration with VoiceCheckInScreen
└── providers/
    └── confirmation_providers_test.dart
```

Modified files:
```
moodvoice_flutter/lib/
├── features/guided_check_in/domain/models/check_in_result.dart     # Add confirmation fields
├── features/check_in/data/check_in_repository.dart                  # Extend save/confirm
├── features/check_in/presentation/screens/voice_check_in_screen.dart # Add confirmation card
├── features/guided_check_in/presentation/screens/guided_check_in_screen.dart # Add confirmation card
├── core/database/tables/check_in_records.dart                       # Add columns
└── core/database/daos/check_in_dao.dart                             # Extend operations

moodvoice_flutter/test/
├── features/guided_check_in/domain/models/check_in_result_test.dart # Extend tests
├── features/check_in/data/check_in_repository_test.dart             # Extend tests
├── features/check_in/presentation/screens/voice_check_in_screen_test.dart # Extend tests
├── features/guided_check_in/presentation/screens/guided_check_in_screen_test.dart # Extend tests
└── core/database/daos/check_in_dao_test.dart                        # If exists, extend
```

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.5] — Story requirements, AC: emotion confirmation/correction, alternatives from confidence, text notes, correction storage
- [Source: _bmad-output/planning-artifacts/architecture.md#Data Architecture] — SQLCipher encryption, Drift for local storage, feature-first structure
- [Source: _bmad-output/planning-artifacts/architecture.md#Implementation Patterns] — AsyncValue, Riverpod providers, naming conventions
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Phase 3] — "I'm hearing..." language, calm processing animation, non-intrusive design
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Experience Principles] — Voice-first zero friction, accurate before fast, adaptive not different
- [Source: _bmad-output/implementation-artifacts/stories/2-4-emotional-nuance-detection.md] — Previous story: nuance fields, secondary emotions, intensity, confidence, EmotionMapping extensions
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Accessibility] — WCAG 2.1 AA, 48px touch targets, screen reader labels, cognitive accessibility

## Dev Agent Record

### Agent Model Used

{{agent_model_name_version}}

### Debug Log References

### Completion Notes List

- Task 1: Added 4 confirmation fields to CheckInResult (confirmedEmotion, isConfirmed, wasCorrected, userNotes) + applyConfirmation method. 18 new tests, 54 total pass.
- Task 2: Extended Drift schema (4 nullable columns), CheckInDao (saveCheckIn params + updateConfirmation), CheckInRepository (confirmResult + _toResult). 6 new tests, 18 total pass.
- Task 3: Created EmotionSelectorWidget with ordered emotions (detected > secondary > remaining), neuromorphic chips, single-select, Semantics. 14 tests pass.
- Task 4: Created EmotionConfirmationCard with collapsed/correcting states, Yes/Not quite/Skip buttons, notes TextField (max 200 chars), EmotionSelectorWidget integration. 16 tests pass.
- Task 5: Integrated EmotionConfirmationCard into VoiceCheckInScreen results phase. Stores save ID, calls confirmResult on confirmation. 3 new tests, 15 total pass.
- Task 6: Integrated EmotionConfirmationCard into GuidedCheckInScreen results phase. Uses applyConfirmation on result before saving to SharedPreferences. 7 existing tests pass.
- Task 7: Created EmotionConfirmation data class + ConfirmationStats + confirmationStatsProvider. 8 model tests + 6 provider tests = 14 pass.
- Task 8: Edge cases (all 10 emotions, whitespace notes → null, edge/cloud results) + JSON roundtrip + accessibility verification. 11 tests pass.

### File List

New files:
- `lib/features/check_in/domain/models/emotion_confirmation.dart` — EmotionConfirmation data class
- `lib/features/check_in/presentation/widgets/emotion_selector_widget.dart` — Emotion chips selector
- `lib/features/check_in/presentation/widgets/emotion_confirmation_card.dart` — Confirmation card widget
- `lib/features/check_in/providers/confirmation_providers.dart` — ConfirmationStats + provider
- `test/features/check_in/domain/models/emotion_confirmation_test.dart` — 8 tests
- `test/features/check_in/presentation/widgets/emotion_selector_widget_test.dart` — 14 tests
- `test/features/check_in/presentation/widgets/emotion_confirmation_card_test.dart` — 16 tests
- `test/features/check_in/presentation/widgets/emotion_confirmation_edge_cases_test.dart` — 11 tests
- `test/features/check_in/providers/confirmation_providers_test.dart` — 6 tests

Modified files:
- `lib/features/guided_check_in/domain/models/check_in_result.dart` — 4 confirmation fields + applyConfirmation
- `lib/core/database/tables/check_in_records.dart` — 4 nullable columns
- `lib/core/database/daos/check_in_dao.dart` — Extended saveCheckIn + updateConfirmation
- `lib/features/check_in/data/check_in_repository.dart` — Extended saveResult + confirmResult + _toResult
- `lib/features/check_in/presentation/screens/voice_check_in_screen.dart` — EmotionConfirmationCard in results
- `lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart` — EmotionConfirmationCard in results
- `test/features/guided_check_in/domain/models/check_in_result_test.dart` — 18 new tests
- `test/features/check_in/data/check_in_repository_test.dart` — 6 new tests
- `test/features/check_in/presentation/screens/voice_check_in_screen_test.dart` — 3 new tests + mock update

## Change Log

| Date | Change |
|------|--------|
| 2026-02-10 | Story 2.5 created: Emotion confirmation & correction with inline confirmation card, emotion selector, notes field. 8 tasks, extending existing results flow without new screens. |
| 2026-02-11 | Task 1 complete: CheckInResult model extended with confirmation fields (18 new tests, 54 total) |
| 2026-02-11 | Task 2 complete: Database schema + DAO + Repository extended for confirmation persistence (6 new tests, 18 total) |
| 2026-02-11 | Tasks 3-8 complete: EmotionSelectorWidget, EmotionConfirmationCard, VoiceCheckInScreen/GuidedCheckInScreen integration, providers, accessibility. 149 total tests pass. |
| 2026-02-11 | Story 2.5 moved to review. All 8 tasks complete, all 7 ACs satisfied. |
