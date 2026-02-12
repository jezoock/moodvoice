# Story 2.7: Adaptive Tone Response System

Status: review

<!-- Note: Validation is optional. Run validate-create-story for quality check before dev-story. -->

## Story

As a user,
I want the app's responses to match my emotional state,
So that I feel understood rather than patronized. (FR15, FR16)

## Acceptance Criteria

1. **Given** the user's emotional state and Readiness Score are determined, **When** the app generates a response, **Then** response tone adapts to one of three levels: Standard (score 6-10, warm/supportive), Neutral (score 3-5, measured/direct), Clinical (score 1-2, gentle/serious/safety-focused)
2. **Given** the tone is selected, **When** the coach generates a response, **Then** the response reflects the specific emotion detected (not generic), includes intensity context, and references secondary emotions when available
3. **Given** the user moves between emotional states across check-ins, **When** the tone shifts, **Then** the shifts feel natural — same personality ("Quiet Coach"), different intensity
4. **Given** the tone is selected, **When** the results view renders, **Then** visual styling adapts to match tone: Standard = full neuromorphic depth/vivid colors, Neutral = reduced glow/softer palette, Clinical = minimal decoration/maximum clarity
5. **Given** the check-in is complete, **When** the tone is selected, **Then** tone selection is persisted in the check-in record for future pattern analysis
6. **Given** the results are displayed, **When** a screen reader is active, **Then** tone-adapted content is fully accessible with appropriate labels (NFR31)

## Tasks / Subtasks

- [x] **Task 1: Enhance Coach Response Generation** (AC: #1, #2, #3)
  - [x] 1.1 Expand `EmotionMapping.generateCoachResponse()` in `lib/features/check_in/data/emotion_mapping.dart`:
    - Currently: 3 generic templates (one per tone level), emotion only used as `$emotion` insert
    - New: Emotion-specific response templates per tone level — 10 emotions × 3 tones = 30 response variants
    - Include emotion name, intensity descriptor, and secondary emotion context in response text
    - Maintain consistent "I'm hearing..." voice across all tones ("same personality, different intensity")
    - Standard responses: warm, affirming, forward-looking
    - Neutral responses: grounded, practical, empathetic without cheerfulness
    - Clinical responses: gentle, safety-focused, minimal pressure
  - [x] 1.2 Add `generateCoachResponse()` overload or enhanced signature:
    - Parameters: `String emotion, String toneLevel, {String intensity = 'moderate', List<String> secondaryEmotions = const []}`
    - Returns richer response that incorporates intensity and secondary emotions
    - Existing signature remains for backward compatibility (calls new with defaults)
  - [x] 1.3 Add response variation support:
    - 2-3 template variants per emotion/tone combination to avoid repetitive responses
    - Use deterministic selection based on timestamp or check-in count (testable, not random)
  - **Tests:** 20 tests (each emotion × tone generates non-empty response, intensity modulation, secondary emotion inclusion, backward compatibility, variation determinism)

- [x] **Task 2: Wire ToneTheme Classes into Results View** (AC: #4)
  - [x] 2.1 The `ToneTheme` classes already exist but are unused:
    - `lib/core/theme/tone_themes/standard_tone_theme.dart`
    - `lib/core/theme/tone_themes/neutral_tone_theme.dart`
    - `lib/core/theme/tone_themes/clinical_tone_theme.dart`
    - Each has `visualIntensity`, `animationCurve`, `animationDuration`, greeting/encouragement phrases
  - [x] 2.2 Create `ToneThemeProvider` in `lib/features/check_in/providers/adaptive_tone_providers.dart`:
    - `Provider.family<ToneThemeData, String>` — takes tone level string, returns theme data
    - `ToneThemeData` value class: bundles visual intensity, animation curve, colors into a single object
    - Uses existing `AppColors.getToneColors()` + tone theme constants
  - [x] 2.3 Create `tone_theme_data.dart` model in `lib/features/check_in/domain/models/`:
    - Fields: `visualIntensity`, `primaryColor`, `accentColor`, `backgroundColor`, `animationCurve`, `animationDuration`, `greetingPrefix`, `encouragementPhrase`
    - Factory constructors: `ToneThemeData.standard()`, `.neutral()`, `.clinical()`
    - Maps from existing ToneTheme class constants
  - **Tests:** 12 tests (factory constructors produce correct values, provider returns correct theme per tone, all 3 tones have distinct visual properties)

- [x] **Task 3: Enhance CoachResponseCard Visual Styling** (AC: #4, #6)
  - [x] 3.1 Update `CoachResponseCard` in `lib/features/guided_check_in/presentation/widgets/coach_response_card.dart`:
    - Currently: uses tone-colored left border only
    - Add: tone-adapted background tint (very subtle, from ToneThemeData backgroundColor)
    - Add: neuromorphic styling matching ReadinessScoreDisplay pattern (shadow + highlight)
    - Adjust shadow/glow intensity based on `ToneThemeData.visualIntensity`
    - Standard: full depth, warm glow
    - Neutral: reduced depth, softer shadow
    - Clinical: minimal depth, near-flat for maximum clarity
  - [x] 3.2 Add encouragement footer line:
    - After main response text, add subtle encouragement from `ToneThemeData.encouragementPhrase`
    - Standard: "You're doing well" (smaller, tertiary text)
    - Neutral: "It's okay to feel this way"
    - Clinical: "You don't have to face this alone"
    - Style: `AppTypography.bodySmall`, `AppColors.textTertiary`
  - [x] 3.3 Add Semantics for screen reader:
    - Include tone context in label: "Coach insight at {toneLevel} tone. {response}. {encouragement}"
    - Ensure all visual changes have non-visual equivalents
  - **Tests:** 16 tests (3 tone levels × visual properties verified, neuromorphic shadows present, encouragement text per tone, accessibility labels, backward compat with existing toneLevel string param)

- [x] **Task 4: Adapt ReadinessScoreDisplay to Tone Theme** (AC: #4)
  - [x] 4.1 Update `ReadinessScoreDisplay` to accept `ToneThemeData`:
    - Add optional `toneThemeData: ToneThemeData?` parameter (backward compat)
    - When provided, use `toneThemeData.visualIntensity` for glow calculations instead of hardcoded values
    - When provided, use `toneThemeData.primaryColor` for border tint
    - Existing `_glowOpacity` getter becomes fallback when toneThemeData is null
  - [x] 4.2 Apply animation curve from ToneThemeData:
    - Wrap score circle reveal in `AnimatedContainer` or `AnimatedOpacity`
    - Use `toneThemeData.animationCurve` and `animationDuration` for entry animation
    - Standard: smooth ease-in-out (800ms)
    - Neutral: gentler ease-out (1000ms, slower)
    - Clinical: very gentle ease-out-cubic (1200ms, slowest — minimal visual stimulation)
  - **Tests:** 10 tests (glow uses visualIntensity from theme data, animation properties applied, backward compat without theme data, each tone level tested)

- [x] **Task 5: Persist Tone Selection in Check-In Records** (AC: #5)
  - [x] 5.1 The `check_in_records` Drift table already has a `toneLevel` column (verify via DAO)
    - If not present: add `toneLevel` text column to `CheckInRecords`, run codegen
    - If present: verify it's being populated correctly
  - [x] 5.2 Verify `CheckInResult.toneLevel` getter is used during save:
    - `CheckInRepository.saveResult()` should persist the tone level from result
    - Verify `CheckInDao` maps the field correctly
  - [x] 5.3 Add `getToneLevelDistribution()` to `CheckInRepository`:
    - Returns `Map<String, int>` counting check-ins per tone level
    - Used for future pattern analysis (Story 3.1+)
    - Simple query: group by toneLevel, count
  - **Tests:** 8 tests (tone level persisted on save, tone distribution counts correct, empty DB returns empty map, all 3 tones tracked separately)

- [x] **Task 6: Integrate Full Tone Pipeline into Screens** (AC: #1, #4, #5)
  - [x] 6.1 Update `VoiceCheckInScreen._buildResultsContent()`:
    - After result available, compute `ToneThemeData` from result's tone level
    - Pass `toneThemeData` to `ReadinessScoreDisplay`
    - Pass enhanced coach response (with intensity + secondary emotions) to display
    - Tone level already saved via `CheckInRepository.saveResult()` — verify
  - [x] 6.2 Update `GuidedCheckInScreen` results section:
    - Guided check-in = first check-in, typically Standard tone (positive experience)
    - Pass `ToneThemeData.standard()` explicitly
  - [x] 6.3 Verify end-to-end: audio → processing → emotion → score → tone → visual adaptation
  - **Tests:** 10 tests (voice check-in renders tone-adapted results, guided check-in uses standard, tone theme affects visual properties, full pipeline from result to display)

- [x] **Task 7: Accessibility & Edge Cases** (AC: #3, #6)
  - [x] 7.1 Verify tone boundary behavior:
    - Score 6 (Standard/Neutral boundary): should be Standard
    - Score 3 (Neutral/Clinical boundary): should be Neutral
    - Score 5 → 4 transition: both Neutral, no jarring change
    - Score 6 → 5 transition: Standard → Neutral, verify smooth styling shift
  - [x] 7.2 Verify all 10 emotions × 3 tones produce valid, non-empty responses
  - [x] 7.3 Screen reader audit:
    - Coach response card announces tone-appropriate content
    - Encouragement phrase is read
    - Visual-only tone indicators have text equivalents
  - [x] 7.4 Visual regression:
    - Verify existing ReadinessScoreDisplay tests still pass (backward compat)
    - Verify CoachResponseCard existing tests still pass
    - Verify no overflow on any tone level at 320px and 480px widths
  - **Tests:** 14 tests (tone boundaries, all emotions generate responses, accessibility labels, responsive rendering, backward compat verification)

## Dev Notes

### Critical: Enhance Existing Components — DO NOT Create New Screens

This story **enhances** existing components with tone-aware behavior. The tone system infrastructure already partially exists — this story COMPLETES it. Do NOT create new screens or navigation.

Primary changes:
1. Richer coach response generation in `EmotionMapping`
2. Wire unused `ToneTheme` classes into the UI via a provider + data model
3. Enhance `CoachResponseCard` visual styling per tone
4. Apply tone-aware animations to `ReadinessScoreDisplay`
5. Persist tone selection for pattern analysis

### What Already Exists — DO NOT Recreate

| Component | Location | Status |
|-----------|----------|--------|
| `ToneLevel` enum | `lib/core/theme/app_colors.dart:118-129` | Defined, working |
| `AppColors.toneStandardPrimary/Neutral/Clinical` | `lib/core/theme/app_colors.dart:42-57` | Defined, underutilized |
| `AppColors.getToneColors()` | `lib/core/theme/app_colors.dart` | Defined, working |
| `StandardToneTheme` | `lib/core/theme/tone_themes/standard_tone_theme.dart` | Defined, UNUSED |
| `NeutralToneTheme` | `lib/core/theme/tone_themes/neutral_tone_theme.dart` | Defined, UNUSED |
| `ClinicalToneTheme` | `lib/core/theme/tone_themes/clinical_tone_theme.dart` | Defined, UNUSED |
| `EmotionMapping.scoreToToneLevel()` | `lib/features/check_in/data/emotion_mapping.dart:23-27` | Working |
| `EmotionMapping.generateCoachResponse()` | `lib/features/check_in/data/emotion_mapping.dart:31-41` | Working, NEEDS ENHANCEMENT |
| `CoachResponseCard` | `lib/features/guided_check_in/presentation/widgets/coach_response_card.dart` | Working, tone border only |
| `ReadinessScoreDisplay._toneLevel` | `lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart:57-61` | Working |
| `ReadinessScoreDisplay._glowOpacity` | `readiness_score_display.dart:74-79` | Working (0.3/0.15/0.08 per tone) |
| `CheckInResult.toneLevel` getter | `lib/features/guided_check_in/domain/models/check_in_result.dart` | Computed from score |

### Coach Response Design — "Same Personality, Different Intensity"

The "Quiet Coach" maintains consistent voice (`"I'm hearing..."`) across all tones. What changes:

| Aspect | Standard (6-10) | Neutral (3-5) | Clinical (1-2) |
|--------|-----------------|---------------|-----------------|
| **Vocabulary** | "vibrant", "wonderful", "strong" | "some", "working through", "complex" | "real difficulty", "carrying something heavy" |
| **Optimism** | Forward-looking, affirming | Present-focused, grounding | Safety-focused, no pressure |
| **Intensity words** | "Strong energy", "confident" | "Moderate tension", "guarded" | "Significant distress", "overwhelmed" |
| **Encouragement** | "You're doing well" | "It's okay to feel this way" | "You don't have to face this alone" |

**Example responses per tone:**

Standard (calm, score 7):
> "I'm hearing calm, steady energy today. That's a good foundation to build on."

Neutral (anxious, score 4):
> "I'm hearing some anxious energy. That's real, and it's okay to sit with it."

Clinical (overwhelmed, score 1):
> "I'm hearing real difficulty right now. Take it one moment at a time — you're not alone."

### Emotion-to-Score Mapping (Existing — DO NOT Change)

```
energized → 9, content → 8, calm → 7, focused → 7,
mixed → 5, tired → 4, anxious → 4, stressed → 3,
sad → 2, overwhelmed → 1
```

### Tone Visual Intensity (Existing Pattern from Story 2.6)

Currently in `ReadinessScoreDisplay._glowOpacity`:
- Standard (score 6+): 0.3 opacity
- Neutral (score 3-5): 0.15 opacity
- Clinical (score 1-2): 0.08 opacity

Story 2.7 formalizes this via `ToneThemeData.visualIntensity`:
- Standard: 1.0 (full intensity)
- Neutral: 0.75 (reduced)
- Clinical: 0.6 (minimal)

### Tone Color Palette (Existing in AppColors)

```
Standard: primary=#6C63FF (purple), accent=#9D97FF, bg=#121212
Neutral:  primary=#78909C (gray),   accent=#90A4AE, bg=#101010
Clinical: primary=#5C6BC0 (indigo),  accent=#7986CB, bg=#0E0E0E, crisis=#E57373
```

### Database Schema — Tone Level Storage

The `check_in_records` table should already have or need a `toneLevel` text column. Verify via `lib/core/database/tables/check_in_records.dart` before assuming. If missing, add column and run:
```bash
dart run build_runner build --delete-conflicting-outputs
```

### Testing Patterns

- `EmotionMapping` is a static utility class — test directly without mocks
- `ToneThemeData` factory constructors — test values match existing ToneTheme constants
- `CoachResponseCard` widget tests — use `MaterialApp` wrapper, test visual properties via BoxDecoration
- `ReadinessScoreDisplay` backward compat — all existing 70+ tests must still pass
- Mock repository for tone distribution query
- `LD_LIBRARY_PATH=.lib` for Drift database tests (WSL2 libsqlite3.so symlink)
- `tester.scrollUntilVisible()` when adding content to ScrollView

### Scope Boundaries

**In scope (Story 2.7):**
- Richer emotion-specific coach responses per tone level
- ToneTheme visual styling applied to results view
- Tone selection persisted for pattern analysis
- Neuromorphic styling adapts per tone
- Accessibility labels include tone context

**Out of scope (deferred):**
- User tone preference settings (Story 3.9)
- Crisis detection → Clinical escalation override (Story 4.3)
- Tone-influenced recommendations (Story 3.6)
- Fixed tone mode toggle (Story 3.9, FR19)

### Previous Story Intelligence (Story 2.6)

Key learnings:
- FittedBox.scaleDown needed for two-digit scores in fixed-size containers
- Adding methods to CheckInRepository requires updating ALL mock implementations across test files
- `tester.scrollUntilVisible()` when content pushes buttons offscreen
- FutureProvider.family for parameterized async operations
- All baseline params optional for backward compat — same pattern for ToneThemeData
- 109 tests, 3 new source + 5 modified source + 5 new test + 13 modified test files

### Git Intelligence

Recent commits:
```
bc53634 feat(check-in): Implement edge voice processing pipeline (Stories 1.6-2.2)
4357ee6 feat(consent): Implement research contribution consent (Story 1-5)
41f0ac5 feat(consent): Implement BIPA-compliant biometric consent flow (Story 1-4)
```

Pattern: feature-first commits with story references, comprehensive test coverage.

### Project Structure Notes

New files:
```
moodvoice_flutter/lib/features/check_in/
├── domain/models/
│   └── tone_theme_data.dart               # ToneThemeData value class
└── providers/
    └── adaptive_tone_providers.dart        # ToneTheme provider

moodvoice_flutter/test/features/check_in/
├── data/
│   └── emotion_mapping_response_test.dart  # Enhanced response tests
├── domain/models/
│   └── tone_theme_data_test.dart           # ToneThemeData tests
├── providers/
│   └── adaptive_tone_providers_test.dart   # Provider tests
└── presentation/widgets/
    ├── coach_response_card_tone_test.dart  # Enhanced card tests
    └── tone_integration_test.dart          # Full pipeline tests
```

Modified files:
```
moodvoice_flutter/lib/
├── features/check_in/data/emotion_mapping.dart                    # Enhanced response generation
├── features/guided_check_in/presentation/widgets/
│   ├── coach_response_card.dart                                   # Tone-adapted neuromorphic styling
│   └── readiness_score_display.dart                               # ToneThemeData integration
├── features/check_in/presentation/screens/voice_check_in_screen.dart  # Tone pipeline integration
├── features/guided_check_in/presentation/screens/guided_check_in_screen.dart  # Standard tone
└── features/check_in/data/check_in_repository.dart                # Tone distribution query

moodvoice_flutter/test/
├── features/check_in/data/emotion_mapping_test.dart               # Extended tests
├── features/guided_check_in/presentation/widgets/
│   └── coach_response_card_test.dart                              # Extended tests
├── features/check_in/presentation/screens/voice_check_in_screen_test.dart  # Extended tests
└── features/guided_check_in/presentation/screens/guided_check_in_screen_test.dart  # Extended
```

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 2.7] — FR15 (tone intensity adjustment), FR16 (Standard/Neutral/Clinical levels)
- [Source: _bmad-output/planning-artifacts/architecture.md#Tone Escalation] — Tone state machine, visual adaptation strategy
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Adaptive Visual States] — Visual intensity per tone, "Quiet Coach" philosophy
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Emotional Design Principles] — "Match Intensity to State", "Insight Over Affirmation"
- [Source: _bmad-output/implementation-artifacts/stories/2-6-readiness-score-display.md] — Previous story: neuromorphic styling, baseline integration, adaptive glow pattern
- [Source: lib/core/theme/tone_themes/] — Existing unused ToneTheme classes with constants
- [Source: lib/core/theme/app_colors.dart] — Tone color palette, ToneLevel enum

## Dev Agent Record

### Agent Model Used

Claude Opus 4.6

### Debug Log References

### Completion Notes List

- Task 1: 79 new tests for emotion-specific response generation (10 emotions × 3 tones × 2 variants = 60 response templates + intensity/secondary emotion support)
- Task 2: 27 tests for ToneThemeData model (22) and adaptive tone provider (5)
- Task 3: 14 new tests for CoachResponseCard tone enhancements (neuromorphic shadows, encouragement footer, accessibility labels)
- Task 4: 10 new tests for ReadinessScoreDisplay tone adaptation (glow opacity from visualIntensity, theme data passthrough)
- Task 5: 6 new tests for tone level persistence in Drift database (column added, distribution query)
- Task 6: 8 new tests for full tone pipeline integration (voice check-in + guided check-in screens)
- Task 7: 43 new tests for accessibility & edge cases (tone boundaries, all 10×3 response matrix, screen reader audit, responsive rendering, backward compat)
- Regression: 1 test modified (cloud_processing_service_test.dart — updated assertion for new emotion-specific responses)
- Total: 187 new tests + 1 modified, 1502 passing (1 pre-existing failure in tutorial_overlay_test unrelated to this story)

### File List

**New source files (3):**
- `lib/features/check_in/domain/models/tone_theme_data.dart`
- `lib/features/check_in/providers/adaptive_tone_providers.dart`

**Modified source files (8):**
- `lib/features/check_in/data/emotion_mapping.dart` — 30 emotion-specific response templates, enhanced response generation
- `lib/features/guided_check_in/presentation/widgets/coach_response_card.dart` — neuromorphic shadows, encouragement footer, tone accessibility
- `lib/features/guided_check_in/presentation/widgets/readiness_score_display.dart` — ToneThemeData integration, visualIntensity-based glow
- `lib/core/database/tables/check_in_records.dart` — added toneLevel column
- `lib/core/database/daos/check_in_dao.dart` — toneLevel persistence, distribution query
- `lib/features/check_in/data/check_in_repository.dart` — tone persistence, distribution method
- `lib/features/check_in/presentation/screens/voice_check_in_screen.dart` — ToneThemeData integration
- `lib/features/guided_check_in/presentation/screens/guided_check_in_screen.dart` — ToneThemeData.standard() for first check-in

**New test files (8):**
- `test/features/check_in/data/emotion_mapping_response_test.dart` (79 tests)
- `test/features/check_in/domain/models/tone_theme_data_test.dart` (22 tests)
- `test/features/check_in/providers/adaptive_tone_providers_test.dart` (5 tests)
- `test/features/check_in/presentation/widgets/coach_response_card_tone_test.dart` (14 tests)
- `test/features/check_in/presentation/widgets/readiness_score_tone_test.dart` (10 tests)
- `test/features/check_in/data/check_in_tone_persistence_test.dart` (6 tests)
- `test/features/check_in/presentation/widgets/tone_integration_test.dart` (8 tests)
- `test/features/check_in/presentation/widgets/tone_accessibility_test.dart` (43 tests)

**Modified test files (10):**
- `test/features/check_in/data/cloud_processing_service_test.dart` — updated assertion for new response format
- 9 mock CheckInRepository files updated with `getToneLevelDistribution()`:
  - `test/features/check_in/presentation/screens/voice_check_in_edge_test.dart`
  - `test/features/check_in/presentation/screens/cloud_error_handling_test.dart`
  - `test/features/check_in/presentation/screens/processing_indicator_test.dart`
  - `test/features/check_in/presentation/screens/accessibility_test.dart`
  - `test/features/check_in/presentation/screens/check_in_navigation_test.dart`
  - `test/features/check_in/providers/confirmation_providers_test.dart`
  - `test/features/check_in/presentation/screens/voice_check_in_screen_test.dart`
  - `test/features/check_in/providers/baseline_providers_test.dart`
  - `test/features/check_in/data/readiness_baseline_service_test.dart`

## Change Log

| Date | Change |
|------|--------|
| 2026-02-11 | Story 2.7 created: Adaptive tone response system — enhanced coach responses, tone theme visual styling, tone persistence. 7 tasks targeting ~90 tests. |
| 2026-02-12 | Story 2.7 implementation complete: 7 tasks, 187 new tests across 8 test files, 2 new source + 8 modified source + 10 modified test files. All 1502 tests pass (1 pre-existing unrelated failure). Status → review. |
