---
stepsCompleted: [1, 2, 3, 4]
status: complete
validatedAt: '2026-01-28'
inputDocuments:
  - '_bmad-output/planning-artifacts/prd.md'
  - '_bmad-output/planning-artifacts/architecture.md'
  - '_bmad-output/planning-artifacts/ux-design-specification.md'
---

# MoodVoice - Epic Breakdown

## Overview

This document provides the complete epic and story breakdown for MoodVoice, decomposing the requirements from the PRD, UX Design if it exists, and Architecture requirements into implementable stories.

## Requirements Inventory

### Functional Requirements

FR1: Users can initiate a voice check-in by speaking naturally without structured prompts
FR2: System can analyze voice recordings to detect emotional state
FR3: Users can choose between edge (on-device) or cloud processing for voice analysis
FR4: System can detect emotional nuance beyond basic categories (e.g., "guarded" vs "annoyed")
FR5: Users can optionally confirm or correct detected emotion after analysis
FR6: System can process voice recordings in foreground only (no background analysis)
FR7: Users can view their daily Emotional Readiness Score (1-10 scale)
FR8: System can calculate Readiness Score based on voice analysis
FR9: System can compare current Readiness Score to user's personal baseline
FR10: System can identify patterns across multiple check-ins (e.g., "3 stressed days in a row")
FR11: System can predict recovery timeframes based on user's historical data
FR12: Users can view their check-in history for the past 7 days
FR13: Users can view monthly insights summarizing emotional patterns
FR14: System can identify triggers correlated with emotional state changes
FR15: System can adjust response tone intensity based on detected emotional state
FR16: System can shift between Standard, Neutral, and Clinical tone levels
FR17: System can provide context-aware recommendations (movement, breathing, etc.)
FR18: System can adapt recommendation intensity based on user's current capacity
FR19: Users can disable adaptive tone and use fixed tone if preferred
FR20: System can recommend external music playlists based on emotional state
FR21: System can provide haptic feedback for breathing exercises
FR22: Users can access crisis hotline numbers at any time (always 1 tap away)
FR23: Users can set up a Trusted Circle of emergency contacts during onboarding
FR24: Users can configure Trusted Circle notification preferences
FR25: System can detect potential crisis indicators in voice and language
FR26: System can prompt "I'm Okay" check before contacting Trusted Circle
FR27: System can notify Trusted Circle contacts via SMS/push when user doesn't respond
FR28: System can escalate tone from Standard to Neutral to Clinical based on detected distress
FR29: System can provide warm handoff to professional resources (hotlines, text lines)
FR30: System can follow up after difficult check-ins with gentler morning prompts
FR31: Crisis resources remain accessible when device is offline
FR32: Users can complete onboarding with clear explanation of voice analysis
FR33: Users can provide explicit consent for biometric (voice) data processing
FR34: Users can choose processing preference (edge vs. cloud) during onboarding
FR35: Users can optionally contribute anonymized data to research
FR36: Users can set up Trusted Circle during onboarding (optional but encouraged)
FR37: Users can configure tiered consent levels for crisis intervention
FR38: System displays required disclaimers about wellness tool limitations
FR39: Users can complete first check-in with guidance during onboarding
FR40: Users can view all data the app has collected about them
FR41: Users can export their check-in history and patterns (PDF/CSV)
FR42: Users can delete all their data from the system
FR43: Users can modify their processing preference (edge/cloud) at any time
FR44: Users can withdraw consent for research contribution at any time
FR45: System encrypts all locally stored emotional data
FR46: System maintains audit logs for crisis detection events
FR47: Users can view and modify Trusted Circle contacts at any time
FR48: Users can configure all notification types individually
FR49: Users can enable/disable morning Readiness reminder (default: off)
FR50: Users can enable/disable pattern insight notifications (default: off)
FR51: Users can enable/disable weekly summary notifications (default: off)
FR52: System respects device Do Not Disturb settings for non-crisis notifications
FR53: Crisis-related notifications can bypass quiet hours when enabled
FR54: Users can view Readiness Score via home screen widget
FR55: Users can initiate check-in directly from home screen widget
FR56: System limits non-crisis notifications to maximum 1 per day by default
FR57: Users can browse check-in history while offline (last 7 days)
FR58: Users can view cached Readiness Score history while offline
FR59: Users can view cached pattern insights while offline
FR60: Users can access Trusted Circle contact information while offline
FR61: System displays clear indicator when device is offline
FR62: System automatically syncs data when connectivity is restored
FR63: System caches crisis resources locally regardless of connectivity

### NonFunctional Requirements

NFR1: Voice check-in completes emotion detection within 3 seconds (cloud) or 2 seconds (edge)
NFR2: App cold start completes within 2 seconds
NFR3: Home screen widget updates within 5 seconds of check-in completion
NFR4: UI interactions respond within 100ms
NFR5: Offline data browsing loads within 500ms
NFR6: Push notifications deliver within 30 seconds of trigger
NFR7: All data in transit encrypted using TLS 1.3
NFR8: All data at rest encrypted using AES-256
NFR9: Voice recordings processed via edge never leave device
NFR10: Cloud-processed voice deleted within 60 seconds of analysis
NFR11: User authentication via secure biometric or PIN (no passwords)
NFR12: API authentication uses short-lived tokens (max 1 hour)
NFR13: Trusted Circle contacts encrypted separately from other data
NFR14: Audit logs for all crisis-related events retained for 90 days
NFR15: No PII in analytics pipeline
NFR16: Data export excludes any third-party identifiers
NFR17: Backend API availability of 99.5% uptime
NFR18: Crisis resources accessible with 99.9% availability
NFR19: Offline mode functional without any network connectivity
NFR20: Trusted Circle SMS delivery uses retry with fallback provider
NFR21: App gracefully degrades when backend unavailable
NFR22: Data sync recovers from interrupted connections without data loss
NFR23: Edge processing functions without any backend connectivity
NFR24: System supports 100,000 daily active users at launch
NFR25: System scales to 1M DAU without architecture changes
NFR26: Voice processing handles 10 concurrent requests per user cohort
NFR27: Database supports 90 days of check-in history per user
NFR28: App meets WCAG 2.1 AA standards for visual UI
NFR29: All UI elements have minimum 4.5:1 contrast ratio
NFR30: All interactive elements have minimum 44x44pt touch targets
NFR31: Screen reader compatibility for all core flows
NFR32: No time-limited interactions except explicit timers (breathing)
NFR33: Voice input works with speech impairments (not just "perfect" speech)
NFR34: Crisis resources accessible via multiple modalities (voice, tap, widget)
NFR35: Spotify/Apple Music integration via standard OAuth 2.0
NFR36: SMS delivery via redundant providers (primary + fallback)
NFR37: Push notifications via FCM (Android) and APNs (iOS)
NFR38: Export format compatible with common tools (CSV, PDF)
NFR39: API versioning supports 2 major versions concurrently
NFR40: HealthKit/Google Fit integration uses standard health data APIs (Phase 2)
NFR41: GDPR-compliant data handling (right to access, delete, portability)
NFR42: CCPA-compliant privacy disclosures
NFR43: BIPA-compliant biometric consent flow
NFR44: HIPAA-compatible architecture (even if not legally required)
NFR45: App Store and Play Store privacy policy requirements met

### Additional Requirements

**From Architecture Document:**

- **Starter Template**: Serverpod 3-package layout (flutter app, shared types, server) - impacts Epic 1 Story 1 project initialization
- Flutter + Serverpod full-stack Dart architecture with type-safe API generation
- State management via Riverpod 3 with AsyncValue patterns throughout
- Local storage using Drift (SQLite) with SQLCipher encryption
- Routing via GoRouter with declarative patterns
- Backend hosted on Fly.io with auto-scaling configuration
- CI/CD via GitHub Actions for build, test, and deployment
- PostgreSQL database via Serverpod ORM
- Redis caching for session management
- Voice processing with separate edge (TFLite) and cloud pipelines
- Data sync strategy: merge (append-only for check-ins, server-wins for settings)
- SMS providers: Twilio (primary) + MessageBird (fallback)
- Push notifications: Firebase FCM
- Music integration: Deep linking to Spotify/Apple Music (no in-app playback)
- Monitoring: Sentry for crash reporting + Grafana Cloud for metrics
- Security: Dual consent storage, separate encryption key for Trusted Circle data, dual audit logging

**From UX Design Specification:**

- Custom design system (no Material/Cupertino) - neuromorphic visual style
- Dark-first palette with adaptive visual intensity matching the tone system
- Responsive breakpoints for tablet/large phone layouts
- WCAG 2.1 AA accessibility compliance required for all components
- Touch targets minimum 48x48dp (exceeding NFR30)
- Animation/transition requirements for emotional state changes
- Error handling UX patterns for voice analysis failures
- Onboarding flow wireframes with consent screens
- Crisis mode visual treatment (distinct styling for escalated states)
- Widget design specifications for iOS WidgetKit and Android Glance

### FR Coverage Map

| FR | Epic | Description |
|----|------|-------------|
| FR1 | Epic 2 | Voice check-in initiation |
| FR2 | Epic 2 | Voice emotion detection |
| FR3 | Epic 2 | Edge/cloud processing choice |
| FR4 | Epic 2 | Emotional nuance detection |
| FR5 | Epic 2 | Emotion confirmation/correction |
| FR6 | Epic 2 | Foreground-only processing |
| FR7 | Epic 2 | Readiness Score display |
| FR8 | Epic 2 | Readiness Score calculation |
| FR9 | Epic 2 | Baseline comparison |
| FR10 | Epic 3 | Multi-check-in pattern identification |
| FR11 | Epic 3 | Recovery timeframe prediction |
| FR12 | Epic 3 | 7-day check-in history |
| FR13 | Epic 3 | Monthly insights |
| FR14 | Epic 3 | Trigger identification |
| FR15 | Epic 2 | Adaptive tone intensity |
| FR16 | Epic 2 | Standard/Neutral/Clinical tones |
| FR17 | Epic 3 | Context-aware recommendations |
| FR18 | Epic 3 | Recommendation intensity adaptation |
| FR19 | Epic 3 | Fixed tone option |
| FR20 | Epic 3 | Music playlist recommendations |
| FR21 | Epic 3 | Haptic feedback for breathing |
| FR22 | Epic 4 | Crisis hotline access |
| FR23 | Epic 4 | Trusted Circle setup |
| FR24 | Epic 4 | Trusted Circle preferences |
| FR25 | Epic 4 | Crisis indicator detection |
| FR26 | Epic 4 | "I'm Okay" check |
| FR27 | Epic 4 | Trusted Circle SMS/push |
| FR28 | Epic 4 | Tone escalation |
| FR29 | Epic 4 | Professional resource handoff |
| FR30 | Epic 4 | Post-crisis follow-up |
| FR31 | Epic 4 | Offline crisis resources |
| FR32 | Epic 1 | Onboarding flow |
| FR33 | Epic 1 | Biometric consent |
| FR34 | Epic 1 | Processing preference choice |
| FR35 | Epic 1 | Research contribution consent |
| FR36 | Epic 1 | Trusted Circle onboarding setup |
| FR37 | Epic 1 | Tiered crisis consent |
| FR38 | Epic 1 | Wellness disclaimers |
| FR39 | Epic 1 | Guided first check-in |
| FR40 | Epic 5 | Data viewing |
| FR41 | Epic 5 | Data export (PDF/CSV) |
| FR42 | Epic 5 | Data deletion |
| FR43 | Epic 5 | Processing preference modification |
| FR44 | Epic 5 | Research consent withdrawal |
| FR45 | Epic 5 | Local data encryption |
| FR46 | Epic 5 | Crisis audit logs |
| FR47 | Epic 5 | Trusted Circle modification |
| FR48 | Epic 6 | Notification configuration |
| FR49 | Epic 6 | Morning reminder toggle |
| FR50 | Epic 6 | Pattern insight notifications |
| FR51 | Epic 6 | Weekly summary notifications |
| FR52 | Epic 6 | Do Not Disturb respect |
| FR53 | Epic 6 | Crisis notification override |
| FR54 | Epic 6 | Widget Readiness display |
| FR55 | Epic 6 | Widget check-in initiation |
| FR56 | Epic 6 | Notification frequency limits |
| FR57 | Epic 7 | Offline history browsing |
| FR58 | Epic 7 | Offline Readiness history |
| FR59 | Epic 7 | Offline pattern insights |
| FR60 | Epic 7 | Offline Trusted Circle access |
| FR61 | Epic 7 | Offline indicator |
| FR62 | Epic 7 | Automatic sync |
| FR63 | Epic 7 | Cached crisis resources |

## Epic List

### Epic 1: Foundation & First-Time Experience
Users can download the app, complete onboarding, provide consent, and understand how MoodVoice works through their first guided check-in.

**User Outcome:** A new user has a fully configured app with their consent preferences set, understands the "quiet coach" concept, and has completed their first voice check-in with guidance.

**FRs covered:** FR32, FR33, FR34, FR35, FR36, FR37, FR38, FR39

**Implementation Notes:**
- Includes Serverpod 3-package project initialization (from Architecture)
- Sets up core app shell, authentication, and consent storage
- First epic must be standalone - provides complete onboarding flow

---

### Epic 2: Voice Check-In & Emotional Understanding
Users can speak naturally and receive accurate emotional understanding with their daily Readiness Score.

**User Outcome:** Users can complete voice check-ins in under 60 seconds and receive meaningful emotional feedback with their Readiness Score compared to their personal baseline.

**FRs covered:** FR1, FR2, FR3, FR4, FR5, FR6, FR7, FR8, FR9, FR15, FR16

**Implementation Notes:**
- Core check-in flow with edge and cloud processing options
- Adaptive tone system (Standard/Neutral/Clinical)
- Builds on Epic 1's consent and user foundation

---

### Epic 3: Pattern Intelligence & Personalized Guidance
Users can see their emotional patterns over time and receive context-aware recommendations matched to their capacity.

**User Outcome:** Users see multi-day trends, receive recovery ETAs based on their history, access monthly insights, and get personalized recommendations (movement, breathing, music).

**FRs covered:** FR10, FR11, FR12, FR13, FR14, FR17, FR18, FR19, FR20, FR21

**Implementation Notes:**
- Pattern recognition across check-ins
- Recommendation engine with adaptive intensity
- Deep linking to Spotify/Apple Music
- Haptic feedback for breathing exercises

---

### Epic 4: Safety Net & Trusted Circle
Users have a protective safety net with crisis detection, Trusted Circle integration, and always-accessible crisis resources.

**User Outcome:** Users feel safer knowing the system is watching out for them, can set up trusted contacts, and have crisis resources always 1 tap away.

**FRs covered:** FR22, FR23, FR24, FR25, FR26, FR27, FR28, FR29, FR30, FR31

**Implementation Notes:**
- Crisis detection (voice + language analysis)
- Trusted Circle with SMS (Twilio + MessageBird) and push (Firebase)
- "I'm Okay" check before external contact
- Separate encryption for Trusted Circle data (from Architecture)

---

### Epic 5: Data Ownership & Privacy Control
Users have full control over their data with viewing, export, and deletion capabilities.

**User Outcome:** Users can see all collected data, export their history (PDF/CSV), delete everything, and modify their privacy preferences at any time.

**FRs covered:** FR40, FR41, FR42, FR43, FR44, FR45, FR46, FR47

**Implementation Notes:**
- Data dashboard showing all collected information
- Export functionality with PDF/CSV generation
- Full data deletion capability
- Audit logs for crisis events (90-day retention)

---

### Epic 6: Engagement Customization & Widgets
Users can customize how and when the app engages with them, including home screen widgets.

**User Outcome:** Users control all notification types, can view Readiness Score from their home screen, and initiate check-ins directly from widgets.

**FRs covered:** FR48, FR49, FR50, FR51, FR52, FR53, FR54, FR55, FR56

**Implementation Notes:**
- iOS WidgetKit and Android Glance implementations
- Notification settings with individual controls
- Quiet hours respect with crisis override
- "Quiet coach" philosophy - minimal defaults

---

### Epic 7: Offline Resilience
Users can access core features even without connectivity, with automatic sync when back online.

**User Outcome:** Users can browse 7-day history, view cached insights, access crisis resources, and see Trusted Circle contacts offline. Data syncs automatically when connectivity returns.

**FRs covered:** FR57, FR58, FR59, FR60, FR61, FR62, FR63

**Implementation Notes:**
- 7-day local cache with SQLCipher encryption
- Clear offline indicator
- Crisis resources always cached
- Merge strategy for sync (append-only check-ins, server-wins settings)

---

## Epic 1: Foundation & First-Time Experience

Users can download the app, complete onboarding, provide consent, and understand how MoodVoice works through their first guided check-in.

### Story 1.1: Project Initialization with Serverpod

As a developer,
I want a fully configured Serverpod 3-package project structure,
So that I can build the MoodVoice app with type-safe APIs and shared models.

**Acceptance Criteria:**

**Given** a new development environment
**When** the project is initialized
**Then** the Serverpod 3-package structure exists (moodvoice_flutter, moodvoice_server, moodvoice_shared)
**And** Flutter app runs on iOS and Android simulators
**And** Serverpod server starts and connects to PostgreSQL
**And** GitHub Actions CI pipeline runs lint, test, and build
**And** core dependencies are configured (Riverpod 3, GoRouter, Drift, SQLCipher)
**And** custom neuromorphic design system foundation is in place
**And** app cold start completes within 2 seconds (NFR2)

---

### Story 1.2: User Authentication Setup

As a new user,
I want to authenticate using biometrics or PIN,
So that my emotional data is protected without remembering passwords.

**Acceptance Criteria:**

**Given** the app is launched for the first time
**When** the user reaches the authentication setup screen
**Then** the user can configure biometric authentication (Face ID/Touch ID/fingerprint)
**And** the user can alternatively set up a 6-digit PIN
**And** authentication tokens are short-lived (max 1 hour) (NFR12)
**And** user profile is created and stored locally with encryption (NFR8)
**And** the authentication flow meets WCAG 2.1 AA standards (NFR28)
**And** all touch targets are minimum 48x48dp

---

### Story 1.3: Welcome & Voice Analysis Explanation

As a new user,
I want to understand how MoodVoice analyzes my voice,
So that I feel informed before providing my consent. (FR32)

**Acceptance Criteria:**

**Given** the user has completed authentication setup
**When** the user views the welcome screens
**Then** the "quiet coach" concept is clearly explained
**And** voice analysis technology is described in plain language (not technical jargon)
**And** the user understands that speaking naturally is all that's required
**And** the difference between edge and cloud processing is explained simply
**And** the user can navigate back and forth between explanation screens
**And** screen reader compatibility works for all content (NFR31)

---

### Story 1.4: Biometric Consent Flow

As a new user,
I want to explicitly consent to voice data processing,
So that I maintain control over my biometric data. (FR33, FR34)

**Acceptance Criteria:**

**Given** the user has viewed the voice analysis explanation
**When** the user reaches the consent screen
**Then** consent options are presented clearly with plain language (no legal jargon)
**And** the user can choose edge processing (voice never leaves device) (NFR9)
**And** the user can choose cloud processing (more accurate, encrypted, deleted in 60s) (NFR10)
**And** consent is captured BEFORE any voice recording occurs (BIPA compliance - NFR43)
**And** the consent choice is stored locally and synced to server
**And** the user cannot proceed without making an explicit choice
**And** the consent timestamp is recorded for compliance

---

### Story 1.5: Research Contribution Consent

As a new user,
I want to optionally contribute my anonymized data to research,
So that I can help improve emotion detection for everyone. (FR35)

**Acceptance Criteria:**

**Given** the user has completed biometric consent
**When** the research contribution screen is displayed
**Then** the purpose of research contribution is clearly explained
**And** full anonymization process is described
**And** the user can opt-in to research contribution
**And** the user can skip/decline without any pressure or guilt
**And** the choice is stored and can be changed later
**And** no PII is ever included in research data (NFR15)

---

### Story 1.6: Trusted Circle Onboarding Setup

As a new user,
I want to set up emergency contacts during onboarding,
So that someone I trust can be notified if I'm in distress. (FR36, FR37)

**Acceptance Criteria:**

**Given** the user has completed consent flows
**When** the Trusted Circle setup screen is displayed
**Then** the purpose of Trusted Circle is explained (protective, not intrusive)
**And** the user can add 1-3 emergency contacts
**And** contacts can be added manually or from device contacts (with permission)
**And** the user can configure tiered consent levels:
  - Level 1: App checks in more frequently
  - Level 2: App sends "I'm Okay" prompt before contacting anyone
  - Level 3: App can notify Trusted Circle if user doesn't respond
**And** the user can skip Trusted Circle setup (but is encouraged to complete)
**And** Trusted Circle data is encrypted with separate key (NFR13)
**And** setup can be completed later from settings

---

### Story 1.7: Wellness Disclaimers Display

As a new user,
I want to see required wellness disclaimers,
So that I understand MoodVoice is not a medical device. (FR38)

**Acceptance Criteria:**

**Given** the user is completing onboarding
**When** the disclaimers screen is displayed
**Then** the following disclaimers are clearly shown:
  - "MoodVoice is a wellness tool, not a medical device"
  - "This is not a substitute for professional mental health care"
  - "If you're in crisis, please contact emergency services or a crisis hotline"
  - "Emotion detection is for self-awareness, not clinical diagnosis"
**And** the user must acknowledge the disclaimers to proceed
**And** acknowledgment timestamp is recorded
**And** crisis hotline numbers are visible on this screen (1 tap away)

---

### Story 1.8: Guided First Check-In

As a new user,
I want guidance through my first voice check-in,
So that I understand how to use MoodVoice effectively. (FR39)

**Acceptance Criteria:**

**Given** the user has completed all consent and disclaimer screens
**When** the guided first check-in begins
**Then** tutorial overlay explains each step of the check-in process
**And** the user is prompted to speak naturally (no structured questions)
**And** microphone permission is requested at this point (not earlier)
**And** the user sees real-time feedback that voice is being captured
**And** processing uses the user's chosen method (edge or cloud)
**And** voice processing completes within 3s (cloud) or 2s (edge) (NFR1)
**And** the user receives their first Readiness Score with explanation
**And** the adaptive tone response demonstrates the "quiet coach" personality
**And** the user can repeat the check-in if they want to try again
**And** onboarding is marked complete and user proceeds to main app

---

## Epic 2: Voice Check-In & Emotional Understanding

Users can speak naturally and receive accurate emotional understanding with their daily Readiness Score.

### Story 2.1: Voice Check-In Initiation

As a user,
I want to start a voice check-in by speaking naturally,
So that I can share how I'm feeling without structured prompts. (FR1, FR6)

**Acceptance Criteria:**

**Given** the user is authenticated and on the home screen
**When** the user taps the check-in button
**Then** the microphone activates in foreground only (no background recording)
**And** visual feedback shows the app is listening (waveform or indicator)
**And** the user can speak naturally without prompts or structured questions
**And** the app detects when the user has finished speaking (silence detection)
**And** the user can manually stop recording if preferred
**And** recording duration is displayed
**And** the check-in can be cancelled at any point
**And** UI responds within 100ms to all interactions (NFR4)

---

### Story 2.2: Edge Voice Processing

As a privacy-conscious user,
I want my voice analyzed entirely on my device,
So that my voice recordings never leave my phone. (FR2, FR3)

**Acceptance Criteria:**

**Given** the user has selected edge processing preference
**When** a voice check-in recording is complete
**Then** the TFLite model processes the audio on-device
**And** voice data never leaves the device (NFR9)
**And** emotion detection completes within 2 seconds (NFR1)
**And** processing works without any network connectivity (NFR23)
**And** the detected emotion result is stored locally with encryption (NFR8)
**And** the raw audio is deleted immediately after processing
**And** processing indicator shows progress to user

---

### Story 2.3: Cloud Voice Processing

As a user who wants maximum accuracy,
I want my voice analyzed by cloud processing,
So that I get the most accurate emotion detection. (FR2, FR3)

**Acceptance Criteria:**

**Given** the user has selected cloud processing preference
**When** a voice check-in recording is complete
**Then** audio is encrypted and transmitted via TLS 1.3 (NFR7)
**And** server processes the audio for emotion detection
**And** emotion detection completes within 3 seconds (NFR1)
**And** audio is deleted from server within 60 seconds of analysis (NFR10)
**And** the detected emotion result is returned and stored locally
**And** if network is unavailable, user is prompted to switch to edge or retry later
**And** processing indicator shows progress to user

---

### Story 2.4: Emotional Nuance Detection

As a user,
I want the app to detect nuanced emotions,
So that I feel truly understood beyond just "happy" or "sad". (FR4)

**Acceptance Criteria:**

**Given** voice processing has completed (edge or cloud)
**When** the emotion detection results are generated
**Then** nuanced emotional states are detected (e.g., "guarded", "anxious", "hopeful", "exhausted")
**And** primary emotion is identified with confidence level
**And** secondary emotions are identified when present
**And** emotional intensity is measured (mild, moderate, strong)
**And** results feel accurate to users (target: 85% alignment with self-reported state)
**And** voice input works with speech variations and impairments (NFR33)

---

### Story 2.5: Emotion Confirmation & Correction

As a user,
I want to confirm or correct the detected emotion,
So that my check-in history accurately reflects how I felt. (FR5)

**Acceptance Criteria:**

**Given** emotion detection has completed and results are displayed
**When** the user views the detected emotion
**Then** the user can confirm the emotion is accurate (single tap)
**And** the user can correct the emotion by selecting from alternatives
**And** alternative emotions are presented based on detection confidence
**And** the user can add a brief text note (optional)
**And** corrections are stored to improve future detection accuracy
**And** the user can skip confirmation and accept the detected emotion
**And** correction flow is optional and non-intrusive

---

### Story 2.6: Readiness Score Display

As a user,
I want to see my Emotional Readiness Score after each check-in,
So that I understand my daily capacity at a glance. (FR7, FR8, FR9)

**Acceptance Criteria:**

**Given** emotion detection and optional confirmation are complete
**When** the Readiness Score is calculated
**Then** the score is displayed on a 1-10 scale
**And** the score is calculated based on detected emotion, intensity, and patterns
**And** the score is compared to user's personal baseline (not generic averages)
**And** visual indicator shows if score is above, at, or below baseline
**And** brief explanation accompanies the score (e.g., "Lower than your usual 6")
**And** the score uses the neuromorphic design with adaptive visual intensity
**And** score history is stored locally for pattern analysis
**And** accessibility: score is announced by screen reader (NFR31)

---

### Story 2.7: Adaptive Tone Response System

As a user,
I want the app's responses to match my emotional state,
So that I feel understood rather than patronized. (FR15, FR16)

**Acceptance Criteria:**

**Given** the user's emotional state and Readiness Score are determined
**When** the app generates a response
**Then** response tone adapts to one of three levels:
  - **Standard**: Warm, supportive, encouraging (score 6-10)
  - **Neutral**: Measured, direct, less cheerful (score 3-5)
  - **Clinical**: Gentle but serious, focused on safety (score 1-2 or crisis indicators)
**And** tone shifts feel natural, not jarring or robotic
**And** the same "personality" is maintained across all tone levels
**And** visual styling adapts to match tone (from UX design spec)
**And** users can disable adaptive tone in settings and choose fixed tone (FR19 - implemented in Epic 3)
**And** tone selection is logged for pattern analysis

---

## Epic 3: Pattern Intelligence & Personalized Guidance

Users can see their emotional patterns over time and receive context-aware recommendations matched to their capacity.

### Story 3.1: Check-In History View

As a user,
I want to view my recent check-in history,
So that I can see how my emotional state has changed over time. (FR12)

**Acceptance Criteria:**

**Given** the user has completed multiple check-ins
**When** the user opens the history view
**Then** the last 7 days of check-ins are displayed
**And** each check-in shows date, time, detected emotion, and Readiness Score
**And** check-ins are displayed in chronological order (newest first)
**And** the user can tap a check-in to see details
**And** visual timeline or calendar view shows patterns at a glance
**And** empty days are indicated (no check-in performed)
**And** history loads within 500ms from local storage (NFR5)
**And** screen reader announces history items correctly (NFR31)

---

### Story 3.2: Multi-Day Pattern Detection

As a user,
I want the app to identify patterns across my check-ins,
So that I understand my emotional trends. (FR10)

**Acceptance Criteria:**

**Given** the user has at least 3 days of check-in history
**When** the pattern engine analyzes the data
**Then** streaks are detected (e.g., "3 stressed days in a row")
**And** weekly patterns are identified (e.g., "Mondays are typically harder")
**And** time-of-day patterns are detected (e.g., "mornings are lower than afternoons")
**And** improvement trends are highlighted (e.g., "trending upward this week")
**And** patterns are displayed in plain language, not statistics
**And** the user can view pattern details with supporting data
**And** patterns update after each new check-in

---

### Story 3.3: Trigger Identification

As a user,
I want the app to identify what triggers my emotional changes,
So that I can anticipate and manage difficult situations. (FR14)

**Acceptance Criteria:**

**Given** the user has sufficient check-in history (2+ weeks)
**When** the trigger analysis runs
**Then** correlations between events and emotional states are identified
**And** day-of-week triggers are detected (e.g., "Thursdays after team meetings")
**And** time-based triggers are identified (e.g., "evenings after long work days")
**And** recovery patterns after specific triggers are shown
**And** triggers are presented as observations, not diagnoses
**And** the user can dismiss or confirm identified triggers
**And** confirmed triggers improve future predictions

---

### Story 3.4: Recovery Prediction

As a user,
I want to see how long recovery typically takes for me,
So that I have hope grounded in my personal data. (FR11)

**Acceptance Criteria:**

**Given** the user has historical data showing recovery patterns
**When** the user is in a low emotional state
**Then** a recovery ETA is displayed based on personal history
**And** prediction uses similar past situations (same triggers, same intensity)
**And** prediction is shown as a range, not exact time (e.g., "usually improves within 4-8 hours")
**And** if insufficient data, no prediction is shown (avoid guessing)
**And** prediction includes what helped in similar past situations
**And** language is hopeful but not dismissive (e.g., "Based on your history...")

---

### Story 3.5: Monthly Insights

As a user,
I want to see a monthly summary of my emotional patterns,
So that I can understand my long-term trends. (FR13)

**Acceptance Criteria:**

**Given** the user has at least 2 weeks of check-in history
**When** the user opens Monthly Insights
**Then** overall emotional trend for the month is displayed
**And** average Readiness Score with comparison to previous month is shown
**And** most common emotional states are listed
**And** identified triggers are summarized
**And** best and hardest days/weeks are highlighted
**And** visual charts show patterns (accessible with alt text - NFR31)
**And** insights are shareable (for therapist conversations) via export
**And** database supports 90 days of history (NFR27)

---

### Story 3.6: Context-Aware Recommendations

As a user,
I want recommendations that match my current capacity,
So that I receive suggestions I can actually follow. (FR17, FR18)

**Acceptance Criteria:**

**Given** the user has completed a check-in
**When** recommendations are generated
**Then** suggestions match current emotional state and capacity
**And** low-capacity states get minimal, easy suggestions (e.g., "just breathe")
**And** medium-capacity states get moderate suggestions (e.g., "5-minute walk")
**And** high-capacity states can receive more involved suggestions
**And** recommendations are based on what has helped this user before
**And** the user can dismiss or try a recommendation
**And** trying a recommendation is tracked for future personalization
**And** no time-limited pressure on recommendations (NFR32)

---

### Story 3.7: Music Playlist Recommendations

As a user,
I want music recommendations that match my emotional state,
So that I can use music to support my mood. (FR20)

**Acceptance Criteria:**

**Given** the user has completed a check-in
**When** music recommendations are offered
**Then** playlist suggestions match current emotional state
**And** both Spotify and Apple Music options are available
**And** tapping a playlist deep links to the respective app
**And** no in-app music playback (deep linking only per Architecture)
**And** if neither app is installed, user is informed gracefully
**And** music recommendations are optional and non-intrusive
**And** OAuth 2.0 is used for any required authentication (NFR35)

---

### Story 3.8: Breathing Exercise with Haptics

As a user,
I want guided breathing exercises with haptic feedback,
So that I can calm down without watching the screen. (FR21)

**Acceptance Criteria:**

**Given** the user selects a breathing exercise recommendation
**When** the exercise begins
**Then** visual guide shows inhale/hold/exhale pattern
**And** haptic feedback pulses in sync with breathing pattern
**And** the user can complete the exercise eyes-closed with haptics only
**And** exercise duration options are available (1 min, 3 min, 5 min)
**And** exercise can be paused or stopped at any time
**And** completion is logged for pattern analysis
**And** no time pressure - user controls the pace (NFR32)
**And** works without network connectivity

---

### Story 3.9: Tone Preference Settings

As a user,
I want to disable adaptive tone and use a fixed tone,
So that I can choose consistency over adaptation. (FR19)

**Acceptance Criteria:**

**Given** the user opens tone settings
**When** the user views tone options
**Then** current tone mode is displayed (Adaptive or Fixed)
**And** the user can switch to Fixed tone mode
**And** in Fixed mode, the user can choose: Standard, Neutral, or Clinical
**And** change takes effect immediately on next response
**And** the user can switch back to Adaptive at any time
**And** setting is persisted locally and synced to server
**And** explanation of each tone level is provided

---

## Epic 4: Safety Net & Trusted Circle

Users have a protective safety net with crisis detection, Trusted Circle integration, and always-accessible crisis resources.

### Story 4.1: Crisis Hotline Access

As a user in distress,
I want to access crisis hotlines with one tap,
So that I can get professional help immediately. (FR22, FR31)

**Acceptance Criteria:**

**Given** the user is anywhere in the app
**When** the user needs crisis resources
**Then** crisis hotline button is always visible (1 tap away)
**And** tapping opens a list of crisis resources:
  - National Suicide Prevention Lifeline
  - Crisis Text Line
  - Local emergency services (911)
**And** phone numbers can be called directly from the app
**And** text lines can be messaged directly
**And** crisis resources are cached locally and work offline (FR31)
**And** crisis resources accessible with 99.9% availability (NFR18)
**And** accessible via multiple modalities: tap, voice command, widget (NFR34)
**And** crisis access is logged for audit purposes (NFR14)

---

### Story 4.2: Trusted Circle Management

As a user,
I want to manage my emergency contacts and their notification preferences,
So that the right people are contacted in the right situations. (FR23, FR24)

**Acceptance Criteria:**

**Given** the user opens Trusted Circle settings
**When** the user manages their contacts
**Then** the user can add up to 3 trusted contacts
**And** each contact requires: name, phone number, relationship
**And** the user can edit or remove existing contacts
**And** for each contact, notification preferences can be set:
  - Notification method: SMS, push, or both
  - Notification threshold: immediate, after "I'm Okay" timeout, never
**And** contacts can be imported from device contacts (with permission)
**And** Trusted Circle data is encrypted with separate key (NFR13)
**And** changes sync to server when online
**And** the user can test notifications to verify contact info

---

### Story 4.3: Crisis Indicator Detection

As a user,
I want the app to detect when I might be in crisis,
So that I can receive appropriate support. (FR25)

**Acceptance Criteria:**

**Given** the user completes a voice check-in
**When** the analysis runs
**Then** crisis indicators are detected in voice patterns (tone, pace, energy)
**And** crisis keywords in speech are identified (if transcription enabled)
**And** detection uses conservative thresholds (minimize false negatives)
**And** detection is probabilistic with confidence levels
**And** high-confidence crisis detection triggers escalation flow
**And** medium-confidence triggers gentler check-in
**And** all crisis detections are logged with timestamps (NFR14)
**And** detection works with edge processing (no network required)

---

### Story 4.4: Tone Escalation System

As a user in distress,
I want the app's tone to shift to be more supportive,
So that I feel the seriousness is acknowledged. (FR28)

**Acceptance Criteria:**

**Given** crisis indicators are detected
**When** the app responds
**Then** tone automatically escalates from current level toward Clinical
**And** escalation is gradual if indicators are moderate
**And** escalation is immediate to Clinical if indicators are severe
**And** Clinical tone is: gentle but serious, focused on safety, direct
**And** the app explicitly acknowledges the user's state
**And** escalated responses always include crisis resource reminder
**And** tone escalation is logged for pattern analysis
**And** visual styling shifts to crisis mode (from UX design spec)

---

### Story 4.5: "I'm Okay" Check Prompt

As a user,
I want to confirm I'm okay before anyone is contacted,
So that I maintain control over who knows about my state. (FR26)

**Acceptance Criteria:**

**Given** crisis indicators are detected and Trusted Circle is configured
**When** the escalation threshold is reached
**Then** the user receives an "I'm Okay" check prompt
**And** prompt is non-judgmental: "Just checking in - are you okay?"
**And** the user can respond: "I'm okay" (cancels notification)
**And** the user can respond: "I need help" (triggers immediate notification)
**And** the user can ignore the prompt
**And** if no response within configured timeout (default: 30 minutes)
**Then** Trusted Circle notification is triggered
**And** timeout duration is configurable by user
**And** prompt uses push notification to reach user even if app is closed

---

### Story 4.6: Trusted Circle Notifications

As a trusted contact,
I want to be notified when my loved one needs support,
So that I can reach out to them. (FR27)

**Acceptance Criteria:**

**Given** the "I'm Okay" check has timed out or user requested help
**When** Trusted Circle notification is triggered
**Then** configured contacts receive notification via their preferred method
**And** SMS uses Twilio as primary provider (NFR36)
**And** if Twilio fails, MessageBird is used as fallback (NFR20)
**And** push notifications sent via Firebase FCM (NFR37)
**And** notification message is caring, not alarming:
  - "[Name] is having a difficult time and might appreciate hearing from you"
**And** notification does NOT include specific emotional details
**And** delivery confirmation is tracked
**And** retry logic attempts delivery up to 3 times
**And** push notifications deliver within 30 seconds (NFR6)
**And** all notification attempts are audit logged (NFR14)

---

### Story 4.7: Professional Resource Handoff

As a user in crisis,
I want a warm handoff to professional resources,
So that I feel supported, not abandoned. (FR29)

**Acceptance Criteria:**

**Given** the user is in Clinical tone mode or has requested help
**When** professional resources are offered
**Then** handoff feels supportive: "You don't have to handle this alone"
**And** options are presented clearly:
  - Call crisis hotline (one tap to dial)
  - Text crisis line (one tap to message)
  - Find local therapists (link to resources)
**And** the app offers to stay with the user: "I'm here while you reach out"
**And** after handoff, app checks in: "Were you able to connect?"
**And** handoff is positioned as "bridge to help, not replacement"
**And** user is never forced to use professional resources
**And** all handoff interactions are logged (NFR14)

---

### Story 4.8: Post-Crisis Follow-Up

As a user who had a difficult night,
I want gentler follow-up the next morning,
So that I don't feel judged or overwhelmed. (FR30)

**Acceptance Criteria:**

**Given** the user had a check-in with crisis indicators or Clinical tone
**When** the next day's first interaction occurs
**Then** morning prompt is gentler than usual
**And** tone acknowledges yesterday: "Yesterday was hard. How are you today?"
**And** no pressure to check in immediately
**And** Readiness Score expectation is adjusted (don't highlight "below baseline")
**And** recommendations are minimal and easy
**And** crisis resources remain prominently accessible
**And** follow-up continues for 48 hours after crisis event
**And** if pattern of crisis events detected, suggest professional support

---

## Epic 5: Data Ownership & Privacy Control

Users have full control over their data with viewing, export, and deletion capabilities.

### Story 5.1: Data Dashboard

As a user,
I want to see all the data the app has collected about me,
So that I can understand what information exists. (FR40)

**Acceptance Criteria:**

**Given** the user opens the Data Dashboard
**When** the dashboard loads
**Then** all collected data categories are displayed:
  - Check-in history (dates, emotions, scores)
  - Pattern analysis results
  - Consent preferences
  - Trusted Circle contacts (names only, not full details)
  - Notification settings
  - Processing preference (edge/cloud)
**And** data is organized in clear, understandable sections
**And** the user can drill into each category for details
**And** no raw audio is stored (confirmation displayed)
**And** dashboard is accessible and screen-reader compatible (NFR31)
**And** complies with GDPR right to access (NFR41)

---

### Story 5.2: Data Export

As a user,
I want to export my check-in history and patterns,
So that I can share with my therapist or keep my own records. (FR41)

**Acceptance Criteria:**

**Given** the user requests a data export
**When** the export is generated
**Then** the user can choose format: PDF or CSV (NFR38)
**And** PDF export includes:
  - Summary of emotional patterns
  - Readiness Score history with visualization
  - Monthly insights
  - Check-in timeline
**And** CSV export includes:
  - Raw check-in data (date, time, emotion, score)
  - Pattern data in tabular format
**And** export excludes third-party identifiers (NFR16)
**And** export is generated locally (no server round-trip required)
**And** the user can share export via system share sheet
**And** export complies with GDPR data portability (NFR41)

---

### Story 5.3: Full Data Deletion

As a user,
I want to delete all my data from the system,
So that I can exercise my right to be forgotten. (FR42)

**Acceptance Criteria:**

**Given** the user requests full data deletion
**When** the deletion flow begins
**Then** clear warning explains what will be deleted
**And** the user must confirm deletion with explicit action
**And** all local data is permanently deleted:
  - Check-in history
  - Pattern analysis
  - Consent records
  - Trusted Circle contacts
  - User preferences
**And** deletion request is sent to server to purge cloud data
**And** deletion is irreversible (user is warned)
**And** app returns to fresh onboarding state after deletion
**And** complies with GDPR right to erasure (NFR41)
**And** complies with CCPA deletion rights (NFR42)

---

### Story 5.4: Processing Preference Change

As a user,
I want to change my processing preference anytime,
So that I can adjust my privacy/accuracy tradeoff. (FR43)

**Acceptance Criteria:**

**Given** the user opens processing settings
**When** the user views current preference
**Then** current setting is clearly displayed (Edge or Cloud)
**And** the user can switch to the other option
**And** explanation of each option is provided:
  - Edge: Voice never leaves device, slightly less accurate
  - Cloud: More accurate, encrypted, deleted in 60 seconds
**And** change takes effect for the next check-in
**And** no re-consent required (original consent covers both)
**And** setting is persisted locally and synced to server
**And** historical data is not reprocessed

---

### Story 5.5: Research Consent Withdrawal

As a user,
I want to withdraw my research contribution consent,
So that my future data is not used for research. (FR44)

**Acceptance Criteria:**

**Given** the user previously opted into research contribution
**When** the user opens research settings
**Then** current research consent status is displayed
**And** the user can withdraw consent with one action
**And** withdrawal takes effect immediately
**And** already-contributed anonymized data cannot be removed (explained to user)
**And** future data will not be contributed to research
**And** the user can opt back in at any time
**And** no guilt or pressure language when withdrawing
**And** no PII was ever included in research data (NFR15)

---

### Story 5.6: Local Data Encryption

As a user,
I want my local data to be encrypted,
So that my emotional data is protected if my device is lost. (FR45)

**Acceptance Criteria:**

**Given** the app stores data locally
**When** data is written to local storage
**Then** all emotional data is encrypted using SQLCipher
**And** encryption uses AES-256 (NFR8)
**And** encryption key is derived from user authentication
**And** encrypted data is unreadable without app authentication
**And** encryption is transparent to the user (no extra steps)
**And** Drift ORM integrates seamlessly with SQLCipher
**And** performance impact is minimal (data loads within 500ms - NFR5)

---

### Story 5.7: Crisis Audit Logs

As a user,
I want to see a log of crisis-related events,
So that I can understand what happened and when. (FR46)

**Acceptance Criteria:**

**Given** the user opens the audit log view
**When** crisis events have occurred
**Then** all crisis-related events are listed chronologically:
  - Crisis indicators detected (date, time, severity)
  - "I'm Okay" checks sent and responses
  - Trusted Circle notifications triggered
  - Professional resource handoffs offered
**And** logs are retained for 90 days (NFR14)
**And** the user can see what was sent to Trusted Circle
**And** logs do NOT include message content to contacts
**And** logs are stored locally with encryption
**And** logs can be exported as part of data export

---

### Story 5.8: Trusted Circle Settings Access

As a user,
I want to modify my Trusted Circle contacts anytime,
So that I can keep my emergency contacts up to date. (FR47)

**Acceptance Criteria:**

**Given** the user opens Trusted Circle settings
**When** the user manages contacts
**Then** all existing contacts are displayed
**And** the user can add new contacts (up to 3 total)
**And** the user can edit existing contact details
**And** the user can remove contacts
**And** the user can update notification preferences per contact
**And** changes take effect immediately
**And** Trusted Circle data remains separately encrypted (NFR13)
**And** the user can test notifications to verify changes
**And** removing all contacts disables Trusted Circle feature (with warning)

---

## Epic 6: Engagement Customization & Widgets

Users can customize how and when the app engages with them, including home screen widgets.

### Story 6.1: Notification Settings Dashboard

As a user,
I want to configure all notification types individually,
So that I control how the app communicates with me. (FR48)

**Acceptance Criteria:**

**Given** the user opens notification settings
**When** the settings dashboard loads
**Then** all notification types are listed with toggle controls:
  - Morning Readiness Reminder
  - Pattern Insight Notifications
  - Weekly Summary
  - Crisis Check-Ins ("I'm Okay" prompts)
**And** each notification type shows current status (on/off)
**And** the user can toggle each type independently
**And** changes take effect immediately
**And** settings are persisted locally and synced to server
**And** "quiet coach" philosophy: minimal defaults (most off by default)
**And** crisis notifications have warning if disabled

---

### Story 6.2: Morning Readiness Reminder

As a user,
I want an optional morning reminder to check in,
So that I can build a consistent check-in habit. (FR49)

**Acceptance Criteria:**

**Given** the user enables morning Readiness reminder
**When** the configured time arrives
**Then** a gentle push notification is sent: "Good morning. Ready for your check-in?"
**And** notification is delivered via FCM/APNs (NFR37)
**And** the user can configure reminder time (default: 7:00 AM)
**And** tapping notification opens the app to check-in flow
**And** reminder respects Do Not Disturb settings (FR52)
**And** default setting is OFF (user must opt-in)
**And** the user can snooze or dismiss from notification
**And** push delivers within 30 seconds of scheduled time (NFR6)

---

### Story 6.3: Pattern Insight Notifications

As a user,
I want to be notified about significant emotional patterns,
So that I can act on insights without opening the app. (FR50)

**Acceptance Criteria:**

**Given** the user enables pattern insight notifications
**When** a significant pattern is detected
**Then** a notification is sent with the insight:
  - "You've been stressed 3 days in a row"
  - "Your afternoons have been improving this week"
  - "Today might be harder based on your patterns"
**And** notifications are actionable (tap to see details)
**And** maximum 1 pattern notification per day
**And** respects Do Not Disturb settings
**And** default setting is OFF (user must opt-in)
**And** insights are phrased helpfully, not alarmingly

---

### Story 6.4: Weekly Summary Notifications

As a user,
I want a weekly recap of my emotional patterns,
So that I can reflect on my week. (FR51)

**Acceptance Criteria:**

**Given** the user enables weekly summary notifications
**When** the end of the week arrives (configurable day)
**Then** a notification is sent: "Your weekly emotional summary is ready"
**And** tapping opens the weekly summary view
**And** summary includes:
  - Average Readiness Score for the week
  - Trend compared to previous week
  - Most common emotional states
  - Brief pattern insights
**And** default day is Sunday evening
**And** default setting is OFF (user must opt-in)
**And** respects Do Not Disturb settings

---

### Story 6.5: Quiet Hours & DND Respect

As a user,
I want non-urgent notifications to respect my quiet time,
So that I'm not disturbed when I need rest. (FR52, FR56)

**Acceptance Criteria:**

**Given** the device has Do Not Disturb enabled
**When** a non-crisis notification would be sent
**Then** the notification is held until DND is disabled
**And** system DND settings are detected automatically
**And** the app also has its own quiet hours setting (default: 10pm-7am)
**And** users can customize quiet hours
**And** non-crisis notifications limited to max 1 per day (FR56)
**And** queued notifications are delivered when quiet hours end
**And** stale notifications (>24h old) are discarded

---

### Story 6.6: Crisis Notification Override

As a user who needs safety features,
I want crisis notifications to reach me even during quiet hours,
So that safety is never compromised. (FR53)

**Acceptance Criteria:**

**Given** the user has crisis features enabled
**When** a crisis-related notification needs to be sent
**Then** the notification bypasses Do Not Disturb
**And** the notification bypasses app quiet hours
**And** crisis notifications include:
  - "I'm Okay" check prompts
  - Trusted Circle alerts (to contacts, not from app)
  - Critical follow-up after crisis events
**And** the user is warned about this during Trusted Circle setup
**And** user can disable crisis override (with strong warning)
**And** Android: uses high-priority notification channel
**And** iOS: uses critical alert entitlement if approved

---

### Story 6.7: iOS Home Screen Widget

As an iOS user,
I want a home screen widget showing my Readiness Score,
So that I can see my status and check in without opening the app. (FR54, FR55)

**Acceptance Criteria:**

**Given** the user adds the MoodVoice widget to their home screen
**When** the widget is displayed
**Then** current Readiness Score is shown prominently
**And** last check-in time is displayed
**And** visual indicator shows if score is above/at/below baseline
**And** tapping the score area opens the app to dashboard
**And** "Check In" button deep links to check-in flow (FR55)
**And** widget updates within 5 seconds of check-in completion (NFR3)
**And** widget shows "No check-in today" if none performed
**And** widget uses WidgetKit framework
**And** widget respects privacy (no emotional details on home screen)
**And** multiple widget sizes supported (small, medium)

---

### Story 6.8: Android Home Screen Widget

As an Android user,
I want a home screen widget showing my Readiness Score,
So that I can see my status and check in without opening the app. (FR54, FR55)

**Acceptance Criteria:**

**Given** the user adds the MoodVoice widget to their home screen
**When** the widget is displayed
**Then** current Readiness Score is shown prominently
**And** last check-in time is displayed
**And** visual indicator shows if score is above/at/below baseline
**And** tapping the score area opens the app to dashboard
**And** "Check In" button deep links to check-in flow (FR55)
**And** widget updates within 5 seconds of check-in completion (NFR3)
**And** widget shows "No check-in today" if none performed
**And** widget uses Jetpack Glance framework
**And** widget respects privacy (no emotional details on home screen)
**And** widget is resizable
**And** widget works on Android 8.0+ (API 26+)

---

## Epic 7: Offline Resilience

Users can access core features even without connectivity, with automatic sync when back online.

### Story 7.1: Offline Check-In History

As a user without internet connectivity,
I want to browse my recent check-in history,
So that I can review my emotional patterns anywhere. (FR57)

**Acceptance Criteria:**

**Given** the device has no network connectivity
**When** the user opens check-in history
**Then** the last 7 days of check-ins are available
**And** each check-in shows date, time, emotion, and Readiness Score
**And** check-in details are fully accessible
**And** data loads within 500ms from local cache (NFR5)
**And** no error messages or spinners for cached data
**And** history view clearly indicates data is from local cache
**And** offline mode is fully functional without backend (NFR19)

---

### Story 7.2: Offline Readiness History

As a user without internet connectivity,
I want to view my Readiness Score history,
So that I can see my trends even when offline. (FR58)

**Acceptance Criteria:**

**Given** the device has no network connectivity
**When** the user views Readiness Score history
**Then** cached Readiness Scores are displayed
**And** score timeline/chart is fully rendered from local data
**And** baseline comparisons are calculated from cached data
**And** data loads within 500ms (NFR5)
**And** visual indicators work correctly offline
**And** the user can see score trends for cached period

---

### Story 7.3: Offline Pattern Insights

As a user without internet connectivity,
I want to view my cached pattern insights,
So that I can reflect on my patterns anywhere. (FR59)

**Acceptance Criteria:**

**Given** the device has no network connectivity
**When** the user opens pattern insights
**Then** previously generated insights are displayed
**And** multi-day patterns are shown from cached data
**And** trigger correlations are accessible
**And** monthly insights (if previously viewed) are available
**And** insights load within 500ms (NFR5)
**And** note indicates insights may not reflect latest check-ins
**And** new insights cannot be generated until online

---

### Story 7.4: Offline Trusted Circle Access

As a user without internet connectivity,
I want to access my emergency contact information,
So that I can reach out to my Trusted Circle manually. (FR60)

**Acceptance Criteria:**

**Given** the device has no network connectivity
**When** the user opens Trusted Circle
**Then** all configured contacts are displayed
**And** contact names and phone numbers are accessible
**And** the user can tap to call contacts (uses device phone)
**And** the user can tap to send SMS (uses device messaging)
**And** contact data is stored locally with separate encryption (NFR13)
**And** data loads immediately from encrypted local storage
**And** note indicates automatic notifications require connectivity

---

### Story 7.5: Offline Status Indicator

As a user,
I want to clearly see when I'm offline,
So that I understand which features are limited. (FR61)

**Acceptance Criteria:**

**Given** the device loses network connectivity
**When** the app is in use
**Then** a clear offline indicator is displayed (banner or icon)
**And** indicator is visible but not intrusive
**And** tapping the indicator shows which features are limited:
  - Voice check-ins: Edge only (cloud unavailable)
  - Sync: Queued until online
  - Trusted Circle notifications: Manual only
  - New insights: Unavailable
**And** indicator disappears when connectivity is restored
**And** app gracefully degrades (NFR21)
**And** no error dialogs for expected offline behavior

---

### Story 7.6: Automatic Data Sync

As a user returning online,
I want my data to sync automatically,
So that I don't lose any check-ins or changes. (FR62)

**Acceptance Criteria:**

**Given** the device was offline and had pending changes
**When** network connectivity is restored
**Then** sync begins automatically in the background
**And** pending check-ins are uploaded to server
**And** settings changes are synced
**And** sync uses merge strategy:
  - Check-ins: append-only (no conflicts)
  - Settings: server-wins (latest timestamp)
**And** sync recovers from interrupted connections (NFR22)
**And** no data loss occurs during sync
**And** subtle indicator shows sync in progress
**And** sync completion is confirmed (no user action needed)

---

### Story 7.7: Cached Crisis Resources

As a user without internet connectivity,
I want crisis resources to be available,
So that I can get help even when offline. (FR63)

**Acceptance Criteria:**

**Given** the device has no network connectivity
**When** the user accesses crisis resources
**Then** all crisis hotline numbers are displayed
**And** crisis text line information is available
**And** local emergency number (911) is accessible
**And** resources were cached during initial app setup
**And** resources are updated whenever app is online
**And** tapping phone numbers initiates device call
**And** crisis resources have 99.9% availability (NFR18)
**And** crisis button remains visible and functional offline
**And** resources accessible via multiple modalities (NFR34)
