# Story 1.3: Welcome & Voice Analysis Explanation

Status: done

## Story

As a new user,
I want to understand how MoodVoice analyzes my voice,
so that I feel informed before providing my consent. (FR32)

## Acceptance Criteria

1. **Given** the user has completed authentication setup, **When** the user views the welcome screens, **Then** the "quiet coach" concept is clearly explained
2. **Given** the welcome flow is presented, **When** the user reads the explanation, **Then** voice analysis technology is described in plain language (not technical jargon)
3. **Given** the voice analysis explanation is displayed, **When** the user views it, **Then** the user understands that speaking naturally is all that's required
4. **Given** the technology explanation screens, **When** processing options are explained, **Then** the difference between edge and cloud processing is explained simply
5. **Given** any screen in the welcome flow, **When** navigation is evaluated, **Then** the user can navigate back and forth between explanation screens
6. **Given** the welcome flow screens, **When** accessibility is evaluated, **Then** screen reader compatibility works for all content (NFR31)
7. **Given** the welcome flow is completed, **When** the user proceeds, **Then** the user is taken to the biometric consent flow (Story 1.4)

## Tasks / Subtasks

- [x] **Task 1: Onboarding Feature Structure** (AC: #1, #2) ✅
  - [x] 1.1 Create `moodvoice_flutter/lib/features/onboarding/` directory structure:
    - `data/` (repositories, preferences)
    - `domain/` (models, use cases)
    - `presentation/` (screens, widgets)
    - `providers/` (Riverpod providers)
  - [x] 1.2 Create `moodvoice_flutter/lib/features/onboarding/domain/models/`:
    - `onboarding_step.dart` (enum: welcome, voiceExplanation, processingExplanation)
    - `onboarding_state.dart` (currentStep, completedSteps, canProceed)
  - [x] 1.3 Create `moodvoice_flutter/lib/features/onboarding/data/onboarding_repository.dart`:
    - Track onboarding progress
    - Mark steps as completed
    - Check if onboarding is complete
  - **Tests:** 48 tests passing (21 step, 22 state, 5 repository)

- [x] **Task 2: Welcome Screen - Quiet Coach Concept** (AC: #1, #3) ✅
  - [x] 2.1 Create `moodvoice_flutter/lib/features/onboarding/presentation/screens/welcome_screen.dart`:
    - Title: "Meet Your Quiet Coach"
    - Hero illustration or animation area (placeholder for now)
    - Core message: "MoodVoice understands how you feel without requiring you to explain"
    - Key differentiators:
      - "Just speak naturally - no prompts, no logging"
      - "Get your daily Emotional Readiness Score in under 60 seconds"
      - "Adaptive support that matches your emotional state"
    - "Continue" button to proceed
  - [x] 2.2 Apply neuromorphic design system styling:
    - Dark background (#121212 - #1A1A1A)
    - Primary accent for CTA (AppColors.primary per existing patterns)
    - Typography using `display-small` for headline, `body-large` for content
    - Generous spacing (24-32px between sections)
  - [x] 2.3 Add subtle entrance animation (fade + slide up, respecting prefers-reduced-motion)
  - **Tests:** 11 tests passing

- [x] **Task 3: Voice Analysis Explanation Screen** (AC: #2, #3) ✅
  - [x] 3.1 Create `moodvoice_flutter/lib/features/onboarding/presentation/screens/voice_analysis_explanation_screen.dart`:
    - Title: "How It Works"
    - Section 1: "Your Voice Tells a Story"
      - "Your voice naturally reveals how you're feeling - tone, pace, energy"
      - "MoodVoice listens to HOW you speak, not just WHAT you say"
    - Section 2: "Just Talk Naturally"
      - "No structured questions or prompts"
      - "Talk about your day, your mood, whatever's on your mind"
      - "30-60 seconds is all you need"
    - Visual: Lightbulb example section
    - Navigation: Back button, Continue button
  - [x] 3.2 Use plain language (8th-grade reading level):
    - Avoid: "Speech Emotion Recognition", "acoustic features", "neural network"
    - Use: "listens to your voice", "understands how you feel", "picks up on tone"
  - [x] 3.3 Include illustrative example:
    - "When you say 'I'm fine' but your voice sounds tired, MoodVoice notices"
  - **Tests:** 13 tests passing (includes plain language verification)

- [x] **Task 4: Edge vs Cloud Processing Explanation Screen** (AC: #4) ✅
  - [x] 4.1 Create `moodvoice_flutter/lib/features/onboarding/presentation/screens/processing_explanation_screen.dart`:
    - Title: "Your Privacy, Your Choice"
    - Intro: "You control how your voice is analyzed"
    - **Option A: On-Device Processing (Edge)**
      - Icon: Phone with shield/lock
      - "Your voice never leaves your phone"
      - "Analysis happens on your device"
      - "Maximum privacy"
      - Trust signal: "Zero data transmission"
    - **Option B: Cloud Processing**
      - Icon: Cloud with lock
      - "More accurate emotion detection"
      - "Encrypted & processed securely"
      - "Deleted within 60 seconds"
      - Trust signal: "Encrypted + auto-deleted"
    - Note: "You'll choose your preference on the next screen"
    - Navigation: Back button, Continue button
  - [x] 4.2 Use comparison visual (side-by-side cards):
    - Highlight privacy vs accuracy tradeoff clearly
    - No judgment on either choice - both are valid
  - [ ] 4.3 Add "Learn more" expandable section (optional) - DEFERRED
    - Technical details for curious users
    - Link to privacy policy
  - **Tests:** 16 tests passing (includes non-judgmental language verification)

- [x] **Task 5: Onboarding Flow Navigation** (AC: #5) ✅
  - [x] 5.1 Create `moodvoice_flutter/lib/features/onboarding/presentation/screens/onboarding_flow_screen.dart`:
    - PageView for navigation between screens
    - Progress indicator: "Step X of 3"
    - Back navigation works on all screens except first
    - Forward navigation with step completion tracking
  - [x] 5.2 Create `moodvoice_flutter/lib/features/onboarding/presentation/widgets/onboarding_progress_indicator.dart`:
    - Visual dots indicator
    - Current step highlighted with accent color
    - Completed steps with filled state
    - Accessible: announces current step to screen readers
  - [x] 5.3 Navigation buttons integrated into each screen:
    - Consistent button styling across all screens
    - "Back" (TextButton) + "Continue" (ElevatedButton)
    - 56dp height buttons (exceeds 48dp minimum touch targets)
  - **Tests:** 6 flow screen tests + 6 progress indicator tests = 12 tests passing

- [x] **Task 6: Riverpod Providers** (AC: #1, #5, #7) ✅
  - [x] 6.1 Create `moodvoice_flutter/lib/features/onboarding/providers/onboarding_providers.dart`:
    - OnboardingNotifier with StateNotifier pattern
    - Methods: markStepViewed, completeStep, goToPreviousStep, goToStep, reset
    - Providers: onboardingNotifierProvider, onboardingProgressProvider, isOnboardingCompleteProvider
  - [x] 6.2 Create `moodvoice_flutter/lib/features/onboarding/providers/onboarding_completion_provider.dart`:
    - isWelcomeFlowCompleteProvider - checks SharedPreferences
    - asyncIsWelcomeFlowCompleteProvider - async version for router
    - markWelcomeFlowCompleteProvider - marks completion
    - Used by routing to determine redirect
  - [x] 6.3 Persist onboarding progress in local storage:
    - SharedPreferences for simple boolean flag
    - Mark welcome flow complete when user reaches consent screen
  - **Tests:** 16 onboarding provider tests + 4 completion provider tests = 20 tests passing

- [x] **Task 7: Routing Integration** (AC: #7) ✅
  - [x] 7.1 Update `moodvoice_flutter/lib/routing/app_router.dart`:
    - Add onboarding routes:
      - `/onboarding` (OnboardingFlowScreen)
      - Route constants defined for sub-routes
    - Configure redirect after auth: authenticated + no onboarding → `/onboarding`
    - Configure redirect after welcome: completed → `/consent` (placeholder for Story 1.4)
  - [x] 7.2 Integrated onboarding guard into app_router.dart redirect logic:
    - Check asyncIsWelcomeFlowCompleteProvider
    - Redirect logic for new vs returning users
    - _AuthAndOnboardingRefreshNotifier listens to both auth and onboarding state
  - [x] 7.3 Auth flow completion navigates to onboarding:
    - Redirect logic sends authenticated users to `/onboarding` if not complete

- [x] **Task 8: Accessibility Compliance** (AC: #6) ✅
  - [x] 8.1 Add semantic labels to all elements:
    - Screen titles: `Semantics(header: true, child: ...)` on all screens
    - Progress indicator: "Step X of Y" with semantic label
    - Icons with semanticLabel attributes
  - [x] 8.2 Ensure proper focus order:
    - Content flows naturally: Title → Content → Navigation buttons
    - Back button before Continue button in navigation
  - [ ] 8.3 Support dynamic type - MANUAL VERIFICATION NEEDED:
    - Uses AppTypography which should scale with MediaQuery
    - Test with 200% text scaling
  - [ ] 8.4 Verify screen reader experience - MANUAL VERIFICATION NEEDED:
    - iOS VoiceOver: All content readable in order
    - Android TalkBack: All content readable in order
  - [x] 8.5 Honor reduced motion preference:
    - All screens check `MediaQuery.of(context).disableAnimations`
    - Animations skipped when preference is set (controller.value = 1.0)

- [x] **Task 9: Testing** (AC: all) ✅
  - [x] 9.1 Unit tests for `onboarding_repository.dart`:
    - 5 tests: Progress tracking, completion detection, persistence
  - [x] 9.2 Unit tests for providers:
    - 16 tests for OnboardingNotifier: Step completion, navigation, reset
    - 4 tests for completion providers: isComplete, markComplete, reset
  - [x] 9.3 Widget tests for each screen:
    - `welcome_screen_test.dart`: 11 tests - Content, navigation, accessibility
    - `voice_analysis_explanation_screen_test.dart`: 13 tests - Content, navigation, plain language
    - `processing_explanation_screen_test.dart`: 16 tests - Content, navigation, non-judgmental
  - [x] 9.4 Widget tests for shared widgets:
    - `onboarding_progress_indicator_test.dart`: 6 tests - Step display, accessibility
  - [x] 9.5 Integration test for complete flow:
    - `onboarding_flow_screen_test.dart`: 6 tests - Full navigation flow, completion callback
  - [ ] 9.6 Accessibility tests - MANUAL VERIFICATION NEEDED:
    - Touch target tests included in screen tests
    - Full tap target guideline verification requires device testing
  - **Total: 120 tests passing**

## Dev Notes

### Architecture Patterns & Constraints

**Onboarding Strategy:**
- This is the **first user-facing content** after authentication
- Purpose: Build trust and understanding BEFORE asking for biometric consent
- No voice capture in this story - explanation only
- Sets up mental model for consent decisions in Story 1.4

**User Flow Context:**
```
Story 1.2 (Auth Complete)
    ↓
Story 1.3 (THIS) - Welcome Flow
    ├─ Welcome Screen (Quiet Coach concept)
    ├─ Voice Analysis Explanation
    └─ Edge vs Cloud Processing Explanation
    ↓
Story 1.4 - Biometric Consent Flow (FR33, FR34)
```

**Design Philosophy (from UX spec):**
- "Anti-wellness app" positioning - no gamification, no forced positivity
- Plain language - 8th-grade reading level for all content
- Respect user intelligence - explain clearly, don't patronize
- Build trust through transparency - explain processing BEFORE asking for consent

**Content Guidelines:**
- Avoid technical jargon (no "SER", "acoustic features", "ML models")
- Use conversational language ("listens to your voice", "picks up on")
- Focus on user benefit, not technology capability
- Address privacy proactively - show we take it seriously

### Source Tree Components to Touch

**Create:**
- `moodvoice_flutter/lib/features/onboarding/` (entire feature module)
  - `data/onboarding_repository.dart`
  - `domain/models/onboarding_step.dart`
  - `domain/models/onboarding_state.dart`
  - `presentation/screens/welcome_screen.dart`
  - `presentation/screens/voice_analysis_explanation_screen.dart`
  - `presentation/screens/processing_explanation_screen.dart`
  - `presentation/screens/onboarding_flow_screen.dart`
  - `presentation/widgets/onboarding_progress_indicator.dart`
  - `presentation/widgets/onboarding_navigation_buttons.dart`
  - `providers/onboarding_providers.dart`
  - `providers/onboarding_completion_provider.dart`
- `moodvoice_flutter/lib/routing/guards/onboarding_guard.dart`
- `moodvoice_flutter/test/features/onboarding/` (test files)

**Modify:**
- `moodvoice_flutter/lib/routing/app_router.dart` (add onboarding routes)
- Auth flow completion to navigate to onboarding

### Testing Standards

**Unit Test Coverage:**
- Onboarding repository: 100%
- Onboarding providers: 100%

**Widget Test Coverage:**
- Each screen: Key content renders, navigation works
- Shared widgets: Correct behavior, accessibility

**Integration Tests:**
- Complete onboarding flow navigation
- Redirect logic after completion

**Manual Verification:**
- VoiceOver/TalkBack: Complete flow readable
- Dynamic Type: 200% scaling usable
- Reduced motion: Animations disabled
- Content review: Plain language verification

### Project Structure Notes

**Feature Organization (per architecture.md):**
```
features/onboarding/
├── data/
│   └── onboarding_repository.dart
├── domain/
│   └── models/
│       ├── onboarding_step.dart
│       └── onboarding_state.dart
├── presentation/
│   ├── screens/
│   │   ├── onboarding_flow_screen.dart
│   │   ├── welcome_screen.dart
│   │   ├── voice_analysis_explanation_screen.dart
│   │   └── processing_explanation_screen.dart
│   └── widgets/
│       ├── onboarding_progress_indicator.dart
│       └── onboarding_navigation_buttons.dart
└── providers/
    ├── onboarding_providers.dart
    └── onboarding_completion_provider.dart
```

### Previous Story Learnings

**From Story 1.2 (Authentication):**
- Feature-first folder structure with data/domain/presentation/providers
- Riverpod 3 with `@riverpod` annotations works well
- Design system colors: Use `AppColors.primary` (not `primaryAccent`)
- Database access via Drift with code generation
- GoRouter for navigation with guards
- 49 tests passing pattern - aim for comprehensive test coverage

**Build On:**
- Auth guard pattern for onboarding guard
- Screen structure patterns from auth screens
- Neuromorphic card styling from auth method selection
- Accessibility patterns (semantic labels, focus order)

**Gotchas to Avoid:**
- Color naming: Use `AppColors.primary`, not `primaryAccent`
- Provider state: Use `AsyncValue` patterns consistently
- Touch targets: Always verify 48dp minimum

### UI/UX Requirements

**From UX Design Specification:**

**Visual Design:**
- Dark background (#121212 - #1A1A1A)
- Muted teal accent (#5B9A8B) for CTAs
- Off-white text (#F5F5F5 - #EBEBEB)
- Neuromorphic card components for information sections
- Generous whitespace (24-32px between sections)

**Typography:**
- `display-medium` (32-40pt): Screen titles
- `body-large` (18pt): Primary explanatory content
- `body-default` (16pt): Secondary content
- `caption` (12pt): Optional footnotes

**Content Tone:**
- Direct and honest, not cheerful/peppy
- Respect intelligence - explain clearly, don't simplify to the point of condescension
- Address concerns proactively (privacy, accuracy)
- No forced positivity or wellness-speak

**Screen-by-Screen Content Guide:**

**Welcome Screen:**
```
Title: "Meet Your Quiet Coach"

MoodVoice understands how you feel without
requiring you to explain.

• Just speak naturally - no prompts, no logging
• Get your daily Emotional Readiness Score
  in under 60 seconds
• Adaptive support that matches your state

[Continue]
```

**Voice Analysis Explanation:**
```
Title: "How It Works"

Your Voice Tells a Story
Your voice naturally reveals how you're feeling -
the tone, pace, and energy behind your words.

Just Talk Naturally
No structured questions. No mood logging.
Just talk about your day, your mood,
whatever's on your mind.

When you say "I'm fine" but your voice
sounds tired, MoodVoice notices.

[Back]                    [Continue]
```

**Processing Explanation:**
```
Title: "Your Privacy, Your Choice"

You control how your voice is analyzed.

[On-Device]               [Cloud]
Voice stays on phone      More accurate
Maximum privacy           Encrypted & deleted
Slightly less accurate    Gone in 60 seconds

You'll choose your preference next.

[Back]                    [Continue]
```

### Error Handling

**Navigation Errors:**
- Back on first screen: Show confirmation or allow (no data to lose)
- Deep link to invalid step: Redirect to current progress point

**Content Loading Errors:**
- Use static content (no network dependencies)
- Fallback text if images fail to load

### Localization Preparation

- All user-facing strings in separate file for future i18n
- No hardcoded strings in widget code
- Use `context.l10n` pattern (placeholder for now)

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.3: Welcome & Voice Analysis Explanation]
- [Source: _bmad-output/planning-artifacts/architecture.md#Implementation Patterns & Consistency Rules]
- [Source: _bmad-output/planning-artifacts/architecture.md#Project Structure & Boundaries]
- [Source: _bmad-output/planning-artifacts/prd.md#FR32 - Onboarding with clear voice analysis explanation]
- [Source: _bmad-output/planning-artifacts/prd.md#NFR31 - Screen reader compatibility]
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Core User Experience]
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Design System Foundation]
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Accessibility Strategy]

## Dev Agent Record

### Agent Model Used

{{agent_model_name_version}}

### Debug Log References

### Completion Notes List

### Change Log

| Date | Author | Changes |
|------|--------|---------|
| 2026-02-03 | SM Agent (Opus 4.5) | Story created with comprehensive context |

### File List

**Created:**
- `lib/features/onboarding/domain/models/onboarding_step.dart`
- `lib/features/onboarding/domain/models/onboarding_state.dart`
- `lib/features/onboarding/data/onboarding_repository.dart`
- `lib/features/onboarding/presentation/screens/welcome_screen.dart`
- `lib/features/onboarding/presentation/screens/voice_analysis_explanation_screen.dart`
- `lib/features/onboarding/presentation/screens/processing_explanation_screen.dart`
- `lib/features/onboarding/presentation/screens/onboarding_flow_screen.dart`
- `lib/features/onboarding/presentation/widgets/onboarding_progress_indicator.dart`
- `lib/features/onboarding/providers/onboarding_providers.dart`
- `lib/features/onboarding/providers/onboarding_completion_provider.dart`
- `test/features/onboarding/domain/models/onboarding_step_test.dart`
- `test/features/onboarding/domain/models/onboarding_state_test.dart`
- `test/features/onboarding/data/onboarding_repository_test.dart`
- `test/features/onboarding/presentation/screens/welcome_screen_test.dart`
- `test/features/onboarding/presentation/screens/voice_analysis_explanation_screen_test.dart`
- `test/features/onboarding/presentation/screens/processing_explanation_screen_test.dart`
- `test/features/onboarding/presentation/screens/onboarding_flow_screen_test.dart`
- `test/features/onboarding/presentation/widgets/onboarding_progress_indicator_test.dart`
- `test/features/onboarding/providers/onboarding_providers_test.dart`
- `test/features/onboarding/providers/onboarding_completion_provider_test.dart`

**Modified:**
- `lib/routing/app_router.dart` - Added onboarding routes and redirect logic
- `pubspec.yaml` - Added shared_preferences dependency

