# Story 2.6: Readiness Score Display

Status: review

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a user,
I want to see my Emotional Readiness Score after each check-in compared to my personal baseline,
So that I understand my daily capacity at a glance. (FR7, FR8, FR9)

## Acceptance Criteria

1. **Given** emotion detection and optional confirmation are complete, **When** the Readiness Score is calculated, **Then** the score is displayed on a 1-10 scale
2. **Given** the score is displayed, **When** the score is calculated, **Then** the score is based on detected emotion, intensity, and patterns (via `EmotionMapping.emotionToScore()` already implemented)
3. **Given** the user has previous check-in history, **When** the score is displayed, **Then** the score is compared to user's personal baseline (not generic averages)
4. **Given** the score is displayed with baseline, **When** the user views the result, **Then** a visual indicator shows if score is above, at, or below baseline
5. **Given** the score is displayed with baseline, **When** the user views the result, **Then** a brief explanation accompanies the score (e.g., "Lower than your usual 6")
6. **Given** the score is displayed, **When** the user views the result, **Then** the score uses the neuromorphic design with adaptive visual intensity
7. **Given** the check-in is complete, **When** the score is calculated, **Then** score history is stored locally for pattern analysis (already implemented via `CheckInRepository`)
8. **Given** the score is displayed, **When** a screen reader is active, **Then** the score and baseline comparison are announced by screen reader (NFR31)

## Tasks / Subtasks

- [x] **Task 1: Create Baseline Calculation Service** (AC: #3)
  - [x] 1.1 Create `ReadinessBaselineService` in `lib/features/check_in/data/readiness_baseline_service.dart`:
    - Constructor takes `CheckInRepository` dependency
    - `Future<double?> calculateBaseline()` — returns average readiness score from last 7 check-ins, or `null` if fewer than 2 check-ins exist
    - `Future<BaselineComparison> compareToBaseline(int currentScore)` — returns `BaselineComparison` with baseline value, delta, and comparison direction
    - Baseline uses simple rolling average of last 7 check-ins (not including current)
    - Returns `null` baseline for first-time users (no history = no comparison)
  - [x] 1.2 Create `BaselineComparison` data class in `lib/features/check_in/domain/models/baseline_comparison.dart`:
    - Fields: `baseline: double?` (null if insufficient data), `delta: double` (current - baseline), `direction: BaselineDirection` (enum: above, at, below, unknown)
    - `direction` logic: delta > 0.5 → above, delta < -0.5 → below, else → at, null baseline → unknown
    - `String get displayText` — returns human-readable comparison:
      - above: "Higher than your usual {baseline.round()}"
      - below: "Lower than your usual {baseline.round()}"
      - at: "Right around your usual {baseline.round()}"
      - unknown: "Your first check-ins are building your baseline"
    - Immutable, `==` and `hashCode` overrides
  - **Tests:** 29 tests (17 model + 12 service: baseline from 0/1/2/7+ records, comparison directions, display text, edge cases, null handling)

- [x] **Task 2: Create Baseline Provider** (AC: #3, #5)
  - [x] 2.1 Create `readinessBaselineServiceProvider` in `lib/features/check_in/providers/baseline_providers.dart`:
    - `Provider<ReadinessBaselineService>` that depends on `checkInRepositoryProvider`
  - [x] 2.2 Create `baselineComparisonProvider` as `FutureProvider.family<BaselineComparison, int>`:
    - Takes current readiness score as parameter
    - Calls `ReadinessBaselineService.compareToBaseline(score)`
    - Returns `BaselineComparison` with baseline data
  - **Tests:** 8 tests (provider creation, comparison with various histories, no-history case, loading state)

- [x] **Task 3: Enhance ReadinessScoreDisplay with Baseline** (AC: #3, #4, #5, #6, #8)
  - [x] 3.1 Add baseline parameters to `ReadinessScoreDisplay`:
    - `baseline: double?` — user's calculated baseline (null if no history)
    - `baselineDirection: BaselineDirection` — above/at/below/unknown
    - `baselineDisplayText: String?` — pre-computed display text from `BaselineComparison`
    - All new params optional with defaults for backward compatibility
  - [x] 3.2 Add baseline comparison UI below the score label:
    - Arrow indicator: up arrow (green) for above, down arrow (amber/red) for below, neutral dot for at/unknown
    - Text: baseline display text (e.g., "Lower than your usual 6")
    - Style: `AppTypography.bodySmall` with color matching direction
    - For unknown: softer message "Building your baseline..." in `AppColors.textTertiary`
  - [x] 3.3 Add Score Circle visual enhancement:
    - Wrap score number in a neuromorphic circle container (per UX spec: Readiness Score is primary metric visualization)
    - Circle uses score-colored border/glow (`AppColors.getReadinessColor(score)`)
    - Adaptive visual intensity: stronger glow for standard tone (score 6+), muted for neutral (3-5), minimal for clinical (1-2)
    - Circle size: 180px diameter (matches UX spec responsive component)
  - [x] 3.4 Enhance screen reader support:
    - Update Semantics label to include baseline: "Readiness score: {score} out of 10, {baselineDisplayText}"
    - Add live region announcement when score appears
    - Ensure all new elements have Semantics labels
  - **Tests:** 20 tests (render with/without baseline, all directions, visual indicators, score circle, accessibility labels, backward compat)

- [x] **Task 4: Integrate Baseline into Voice Check-In Screen** (AC: #3, #5)
  - [x] 4.1 Update `VoiceCheckInScreen._buildResultsContent()`:
    - After result is available, read `baselineComparisonProvider(_result!.readinessScore)`
    - Use `ref.watch()` to get the baseline comparison asynchronously
    - Pass baseline data to `ReadinessScoreDisplay`
    - Handle loading state: show score immediately, baseline appears when loaded (no blocking)
  - [x] 4.2 Handle edge cases:
    - First-time user: display text says "Building your baseline..."
    - Offline/DB error: gracefully degrade, show score without baseline
    - Score same as baseline: show "Right around your usual" message
  - **Tests:** 8 widget tests (results with baseline, first-time user, loading state, direction indicators, all 23 screen tests pass)

- [x] **Task 5: Integrate Baseline into Guided Check-In Screen** (AC: #3, #5)
  - [x] 5.1 Update `GuidedCheckInScreen` results section:
    - Guided check-in is the FIRST check-in during onboarding — baseline will always be `unknown`
    - Pass `baseline: null, baselineDirection: BaselineDirection.unknown` to `ReadinessScoreDisplay`
    - Display: "Your first check-ins are building your baseline" message
  - [x] 5.2 No async baseline loading needed for guided check-in (always unknown)
  - **Tests:** 4 widget tests (guided check-in always shows unknown baseline, display text correct)

- [x] **Task 6: Add Baseline-Aware DAO Query** (AC: #3)
  - [x] 6.1 Add to `CheckInDao`:
    - `Future<double?> getAverageReadinessScore({int limit = 7})` — returns average of last N readiness scores, or null if no records
    - Fetches last N rows by timestamp desc, computes average in Dart
  - [x] 6.2 Update `CheckInRepository`:
    - Add `Future<double?> getAverageScore({int limit = 7})` that delegates to DAO
  - [x] 6.3 No codegen needed — implemented in Dart without Drift-generated aggregates
  - **Tests:** 10 tests (average with 0/1/3/7/10 records, null return, correct ordering, fractional averages, limit 1)

- [x] **Task 7: Accessibility & Edge Cases** (AC: #6, #8)
  - [x] 7.1 Score Circle neuromorphic styling:
    - Container with `BoxDecoration`: circular shape, `AppColors.backgroundCard` fill
    - Outer shadow (dark, offset down-right) + inner highlight (light, offset up-left) for neuromorphic depth
    - Score-colored border ring using `AppColors.getReadinessColor(score)` with `.withOpacity(0.3)`
    - Glow effect: outer `BoxShadow` with score color, blur 20px, intensity varies by tone level
  - [x] 7.2 Adaptive visual intensity per tone:
    - Standard (score 6+): full glow (0.3 opacity), vivid score color
    - Neutral (score 3-5): reduced glow (0.15 opacity), slightly muted color
    - Clinical (score 1-2): minimal glow (0.08 opacity), most muted appearance
  - [x] 7.3 Edge cases:
    - Verify score display correct for all 10 score values (1-10)
    - Verify baseline comparison direction transitions (above → at → below)
    - Verify very large baseline delta doesn't break layout (e.g., score 1, baseline 10)
    - Verify score circle renders correctly on compact (320px) and large (480px) screens
    - FittedBox.scaleDown wraps score Row to prevent two-digit overflow in 180px circle
  - [x] 7.4 Full accessibility audit:
    - Screen reader reads score, label, baseline comparison, emotion, coach response in order
    - All new UI elements have Semantics labels
    - Color is not the only indicator of direction (arrows + text supplement color)
  - **Tests:** 30 tests (all 10 scores, neuromorphic rendering, tone-adaptive styling, direction transitions, edge cases, accessibility audit, responsive sizes)

## Dev Notes

### Critical: Enhance Existing Widget — DO NOT Create New Screens

This story **enhances** the existing `ReadinessScoreDisplay` widget and integrates baseline comparison into the existing voice check-in results flow. It does NOT create new screens or navigation. The primary changes are:

1. New service layer: `ReadinessBaselineService` + `BaselineComparison` model
2. Enhanced widget: `ReadinessScoreDisplay` gains baseline comparison text, visual indicator, and score circle
3. Integration: `VoiceCheckInScreen` passes baseline data to the enhanced widget

### Architecture Decision: Baseline Calculation

**Simple rolling average approach:**
- Calculate from last 7 check-ins stored in local Drift DB
- Does NOT include the current check-in being displayed (avoids self-referencing)
- Returns `null` if fewer than 2 check-ins exist (need history for meaningful comparison)
- Threshold for direction: >0.5 delta = above, <-0.5 delta = below, else = at
- This is a local-only calculation — no server round-trip needed

**Why 7 check-ins:** Matches the 7-day history view (Story 3.1) and provides a meaningful recent baseline without being overly influenced by older data.

### Score Calculation — Already Implemented

The readiness score calculation is already fully implemented:
- `EmotionMapping.emotionToScore()` maps emotion labels to scores 1-10
- `EmotionMapping.createResult()` builds `CheckInResult` with score, tone, coach response
- Used by both `EdgeProcessingService` and `CloudProcessingService`
- Score is stored in `CheckInRecords` Drift table via `CheckInRepository`

**What's NEW in this story:** Baseline comparison (FR9), enhanced visual display (neuromorphic score circle), and adaptive visual intensity.

### Emotion-to-Score Mapping (Current)

```
energized → 9, content → 8, calm → 7, focused → 7, mixed → 5,
tired → 4, anxious → 4, stressed → 3, sad → 2, overwhelmed → 1
```

### Score Labels (Current, from ReadinessScoreDisplay)

```
10=Thriving, 9=Energized, 8=Feeling Good, 7=Steady, 6=Okay,
5=Okay, 4=Mixed, 3=Low Energy, 2=Struggling, 1=Need Support
```

**NOTE:** There's a slight discrepancy between `ReadinessScoreDisplay._scoreLabel` (5=Okay) and `CheckInResult.scoreLabel` (5=Mixed). The `ReadinessScoreDisplay` widget is the source of truth for UI display.

### Baseline Display Text Examples

| Score | Baseline | Direction | Display Text |
|-------|----------|-----------|-------------|
| 4 | 6.2 | below | "Lower than your usual 6" |
| 8 | 6.2 | above | "Higher than your usual 6" |
| 6 | 6.2 | at | "Right around your usual 6" |
| 7 | null | unknown | "Your first check-ins are building your baseline" |

### Neuromorphic Score Circle Design

Per UX spec: The Readiness Score is the most important typographic element — large, prominent, with score-colored visualization.

```
┌──────────────────────────────┐
│    ┌─────────────────┐       │
│    │    Neuromorphic  │       │
│    │    Score Circle  │       │
│    │                  │       │
│    │      [ 7 ]       │       │  Score number (72pt, bold, score-colored)
│    │      / 10        │       │  Denominator (smaller, tertiary)
│    │                  │       │
│    └─────────────────┘       │
│         Steady               │  Score label (20pt, score-colored)
│      ↑ Higher than           │  Baseline indicator (arrow + text)
│      your usual 6            │
│                              │
│  "I'm hearing calm           │  Emotion detection line (existing)
│   energy (85%)"              │
│  Moderate intensity          │  Intensity line (existing)
│  Also sensing: focused       │  Secondary emotions (existing)
│                              │
│  ┌──────────────────────┐    │
│  │  Coach Response Card │    │  Existing CoachResponseCard
│  └──────────────────────┘    │
└──────────────────────────────┘
```

### Code Reuse — DO NOT Duplicate

| Component | Location | How to Reuse |
|-----------|----------|-------------|
| `ReadinessScoreDisplay` | `guided_check_in/presentation/widgets/readiness_score_display.dart` | EXTEND with baseline params + score circle |
| `AppColors.getReadinessColor()` | `core/theme/app_colors.dart` | Use for score circle border + glow |
| `CheckInRepository` | `check_in/data/check_in_repository.dart` | Add `getAverageScore()`, used by baseline service |
| `CheckInDao` | `core/database/daos/check_in_dao.dart` | Add `getAverageReadinessScore()` aggregate query |
| `EmotionMapping` | `check_in/data/emotion_mapping.dart` | Already handles score calculation — DO NOT change |
| `VoiceCheckInScreen` | `check_in/presentation/screens/voice_check_in_screen.dart` | Modify `_buildResultsContent()` to pass baseline |
| `GuidedCheckInScreen` | `guided_check_in/presentation/screens/guided_check_in_screen.dart` | Pass unknown baseline to ReadinessScoreDisplay |
| `AppColors` / `AppTypography` | `core/theme/` | Use for all neuromorphic styling |
| `AppTheme` | `core/theme/app_theme.dart` | Use spacing constants |

### Testing Patterns

- `SharedPreferences.setMockInitialValues({})` for tests using guided check-in repo
- `ProviderScope(overrides: [...])` for provider tests
- `LD_LIBRARY_PATH=.lib` for Drift/SQLCipher database tests (WSL2 needs libsqlite3.so symlink)
- `runAsync` + `pump` instead of `pumpAndSettle()` for CircularProgressIndicator tests
- `UncontrolledProviderScope` + `ProviderContainer` for FutureProvider widget tests
- `FutureProvider.family` needs `.call(param)` syntax for overrides
- Baseline widget tests: test with and without baseline to ensure backward compat
- Drift DateTime: use `.toUtc()` in test comparisons
- When adding content to ScrollView, existing tests may fail if buttons scroll offscreen — use `tester.scrollUntilVisible()` to find them

### Drift DAO Aggregate Query Pattern

```dart
// Example pattern for average score query
Future<double?> getAverageReadinessScore({int limit = 7}) async {
  final subquery = select(checkInRecords)
    ..orderBy([(t) => OrderingTerm.desc(t.timestamp)])
    ..limit(limit);

  final rows = await subquery.get();
  if (rows.isEmpty) return null;

  final sum = rows.fold<int>(0, (sum, r) => sum + r.readinessScore);
  return sum / rows.length;
}
```

Note: For simplicity, fetch the rows and compute average in Dart rather than using a complex Drift subquery with aggregates. The dataset is tiny (max 7 rows).

### Previous Story Intelligence (Story 2.5)

Key learnings from Story 2.5:
- `EmotionConfirmationCard` sits below `ReadinessScoreDisplay` in the results view — baseline additions are ABOVE the confirmation card
- `_savedResultId` tracks the DB row ID for post-save updates — can be used to exclude current record from baseline
- `_result` contains the full `CheckInResult` with readiness score — use `_result!.readinessScore` for baseline comparison
- Adding content to the results `SingleChildScrollView` may push the "Done" button offscreen on small screens — ensure scrollability
- Story 2.5 added 149 tests — maintain test discipline, target ~80 tests for this story

### Git Intelligence

Recent commits show feature-first implementation pattern with comprehensive test coverage. Last commit `bc53634` bundled Stories 1.6-2.2 together. Stories 2.3-2.5 are in review (uncommitted changes in working tree).

### Project Structure Notes

New files:
```
moodvoice_flutter/lib/features/check_in/
├── data/
│   └── readiness_baseline_service.dart    # BaselineService
├── domain/models/
│   └── baseline_comparison.dart           # BaselineComparison + BaselineDirection
└── providers/
    └── baseline_providers.dart            # Baseline providers

moodvoice_flutter/test/features/check_in/
├── data/
│   └── readiness_baseline_service_test.dart
├── domain/models/
│   └── baseline_comparison_test.dart
├── presentation/widgets/
│   └── readiness_score_baseline_test.dart  # Extended widget tests
└── providers/
    └── baseline_providers_test.dart
```

Modified files:
```
moodvoice_flutter/lib/
├── features/guided_check_in/presentation/widgets/readiness_score_display.dart  # Add baseline + score circle
├── features/check_in/presentation/screens/voice_check_in_screen.dart          # Pass baseline to display
├── features/guided_check_in/presentation/screens/guided_check_in_screen.dart  # Pass unknown baseline
├── features/check_in/data/check_in_repository.dart                            # Add getAverageScore()
└── core/database/daos/check_in_dao.dart                                       # Add getAverageReadinessScore()

moodvoice_flutter/test/
├── features/guided_check_in/presentation/widgets/readiness_score_display_test.dart  # Extend tests
├── features/check_in/presentation/screens/voice_check_in_screen_test.dart           # Extend tests
├── features/guided_check_in/presentation/screens/guided_check_in_screen_test.dart   # Extend tests
└── features/check_in/data/check_in_repository_test.dart                             # Extend tests
```

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.6] — Story requirements: FR7 (Readiness Score 1-10), FR8 (score calculation from voice), FR9 (personal baseline comparison)
- [Source: _bmad-output/planning-artifacts/architecture.md#Data Architecture] — SQLCipher encryption, Drift for local storage, feature-first structure
- [Source: _bmad-output/planning-artifacts/architecture.md#Implementation Patterns] — AsyncValue, Riverpod providers, naming conventions
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Visual Design Foundation] — Neuromorphic score circle, 180px diameter, score-colored, adaptive visual intensity
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Experience Mechanics Phase 3] — Baseline context: "Lower/higher than your usual X", calm processing feedback
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Accessibility] — WCAG 2.1 AA, screen reader score announcement, 48px touch targets
- [Source: _bmad-output/planning-artifacts/prd.md#FR7-FR9] — Readiness Score display, calculation, baseline comparison
- [Source: _bmad-output/implementation-artifacts/stories/2-5-emotion-confirmation-correction.md] — Previous story: results flow structure, save timing, ScrollView considerations

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6

### Debug Log References

- FittedBox fix: Two-digit score "10" overflowed 180px circle — wrapped Row in `FittedBox(fit: BoxFit.scaleDown)` with horizontal padding
- ScrollUntilVisible fix: Adding 180px score circle pushed "Yes, that's right" button offscreen in voice check-in tests — added `tester.scrollUntilVisible()` before tap
- Mock repo updates: Adding `getAverageScore()` to CheckInRepository required updating mock implementations across 9 test files

### Completion Notes List

- 109 total tests across 8 test files (29 model+service, 8 providers, 20 baseline widget, 8 voice check-in integration, 4 guided check-in, 10 repository aggregate, 30 accessibility)
- All 1315 tests pass in full regression (1 pre-existing failure in tutorial_overlay_test.dart unrelated to Story 2.6)
- BaselineComparison model uses @immutable from meta package with manual == and hashCode
- ReadinessBaselineService requires minimum 2 check-ins for meaningful baseline (returns null for 0-1 records)
- FutureProvider.family used for baselineComparisonProvider — parameterized by current score
- All baseline params optional on ReadinessScoreDisplay for backward compatibility
- Guided check-in always passes unknown baseline (first check-in = no history)
- DAO uses Dart-side average computation (fetch rows, fold) rather than SQL aggregates — dataset is tiny (max 7 rows)

### File List

**New Source Files:**
- `lib/features/check_in/domain/models/baseline_comparison.dart` — BaselineDirection enum + BaselineComparison model
- `lib/features/check_in/data/readiness_baseline_service.dart` — Baseline calculation service
- `lib/features/check_in/providers/baseline_providers.dart` — Riverpod providers for baseline

**Modified Source Files:**
- `lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart` — Added baseline params, neuromorphic score circle, direction indicators, adaptive glow, FittedBox fix
- `lib/features/check_in/presentation/screens/voice_check_in_screen.dart` — Integrated baselineComparisonProvider, passes baseline data to ReadinessScoreDisplay
- `lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart` — Passes hardcoded unknown baseline to ReadinessScoreDisplay
- `lib/features/check_in/data/check_in_repository.dart` — Added getAverageScore() method
- `lib/core/database/daos/check_in_dao.dart` — Added getAverageReadinessScore() aggregate query

**New Test Files:**
- `test/features/check_in/domain/models/baseline_comparison_test.dart` — 17 tests
- `test/features/check_in/data/readiness_baseline_service_test.dart` — 12 tests
- `test/features/check_in/providers/baseline_providers_test.dart` — 8 tests
- `test/features/check_in/presentation/widgets/readiness_score_baseline_test.dart` — 20 tests
- `test/features/check_in/presentation/widgets/readiness_score_accessibility_test.dart` — 30 tests

**Modified Test Files (mock repos + new tests):**
- `test/features/check_in/data/check_in_repository_test.dart` — Added 10 getAverageScore tests
- `test/features/check_in/presentation/screens/voice_check_in_screen_test.dart` — Added 8 baseline integration tests, scrollUntilVisible fix
- `test/features/guided_check_in/presentation/screens/guided_check_in_screen_test.dart` — Added 4 baseline tests
- `test/features/check_in/presentation/screens/voice_check_in_edge_test.dart` — Mock repo updated
- `test/features/check_in/presentation/screens/accessibility_test.dart` — Mock repo updated
- `test/features/check_in/presentation/screens/check_in_navigation_test.dart` — Mock repo updated
- `test/features/check_in/presentation/screens/cloud_error_handling_test.dart` — Mock repo updated
- `test/features/check_in/presentation/screens/processing_indicator_test.dart` — Mock repo updated
- `test/features/check_in/presentation/widgets/emotion_confirmation_card_test.dart` — Mock repo updated
- `test/features/check_in/presentation/widgets/emotion_confirmation_edge_cases_test.dart` — Mock repo updated
- `test/features/check_in/providers/cloud_providers_test.dart` — Mock repo updated
- `test/features/check_in/providers/confirmation_providers_test.dart` — Mock repo updated
- `test/features/check_in/providers/edge_processing_providers_test.dart` — Mock repo updated

## Change Log

| Date | Change |
|------|--------|
| 2026-02-11 | Story 2.6 created: Readiness score baseline comparison, neuromorphic score circle, adaptive visual intensity. 7 tasks targeting ~82 tests. |
| 2026-02-11 | Story 2.6 implemented: All 7 tasks complete. 109 new tests (exceeding ~82 target). 3 new source files, 5 modified source files, 5 new test files, 13 modified test files. Full regression 1315/1316 pass (1 pre-existing failure unrelated to story). |
