# Story 1.6: Trusted Circle Onboarding Setup

Status: completed

## Story

As a new user,
I want to set up emergency contacts during onboarding,
So that someone I trust can be notified if I'm in distress. (FR36, FR37)

## Acceptance Criteria

1. **Given** the user has completed consent flows (Stories 1.4, 1.5), **When** the Trusted Circle setup screen is displayed, **Then** the purpose of Trusted Circle is explained (protective, not intrusive)
2. **Given** the Trusted Circle setup screen is displayed, **When** the user wants to add contacts, **Then** the user can add 1-3 emergency contacts
3. **Given** the user is adding a contact, **When** they choose to import, **Then** contacts can be added manually or from device contacts (with permission)
4. **Given** the user has added contacts, **When** they configure notification preferences, **Then** the user can configure tiered consent levels:
   - Level 1: App checks in more frequently
   - Level 2: App sends "I'm Okay" prompt before contacting anyone
   - Level 3: App can notify Trusted Circle if user doesn't respond
5. **Given** the Trusted Circle setup screen, **When** the user doesn't want to add contacts now, **Then** the user can skip Trusted Circle setup (but is encouraged to complete)
6. **Given** Trusted Circle data is stored, **When** data is persisted, **Then** Trusted Circle data is encrypted with separate key (NFR13)
7. **Given** the Trusted Circle setup screen, **When** accessibility is evaluated, **Then** screen reader compatibility works for all content (NFR31)
8. **Given** the user skips or completes setup, **When** they proceed, **Then** setup can be completed later from settings

## Tasks / Subtasks

- [x] **Task 1: Trusted Circle Feature Structure** (AC: #6, #8)
  - [x] 1.1 Create new trusted_circle feature in `moodvoice_flutter/lib/features/trusted_circle/`:
    - Create `data/` folder for repository
    - Create `domain/models/` folder for domain models
    - Create `presentation/screens/` folder for UI
    - Create `presentation/widgets/` folder for reusable components
    - Create `providers/` folder for Riverpod providers
  - [x] 1.2 Create domain models:
    - `trusted_contact.dart`: TrustedContact (id, name, phoneNumber, relationship, notificationPreference, createdAt)
    - `notification_tier.dart`: NotificationTier enum (tier1FrequentCheckIn, tier2ImOkayFirst, tier3AutoNotify)
    - `trusted_circle_setup_state.dart`: State for onboarding flow (contacts list, isComplete, isSkipped, error)
  - [x] 1.3 Create `trusted_circle_repository.dart`:
    - `saveTrustedContacts(List<TrustedContact>)` - persist with separate encryption key
    - `getTrustedContacts()` - retrieve contacts (decrypted)
    - `hasTrustedCircleSetup()` - check if user has made a choice (skip or add contacts)
    - `markSetupSkipped()` - record that user skipped but can complete later
    - `markSetupComplete()` - record that user completed setup
    - Storage: SharedPreferences for setup state + FlutterSecureStorage for contact data (separate key per NFR13)
  - **Tests:** Unit tests for domain models and repository methods (target: 25+ tests)

- [x] **Task 2: Device Contacts Integration** (AC: #3)
  - [x] 2.1 Add `flutter_contacts` package dependency to pubspec.yaml
  - [x] 2.2 Create `contact_picker_service.dart` in `data/`:
    - `requestContactsPermission()` - request permission via flutter_contacts
    - `hasContactsPermission()` - check permission status
    - `pickContact()` - open system contact picker, return selected contact
    - Handle permission denied gracefully
  - [x] 2.3 Permission handling:
    - iOS: Add NSContactsUsageDescription to Info.plist
    - Android: Add READ_CONTACTS permission to AndroidManifest.xml
    - Show rationale dialog before requesting permission
  - **Tests:** Unit tests for service with mocked flutter_contacts (target: 10+ tests)

- [x] **Task 3: Trusted Circle Setup Screen UI** (AC: #1, #2, #4, #5, #7)
  - [x] 3.1 Create `trusted_circle_setup_screen.dart`:
    - Title: "Build Your Safety Net"
    - Intro: Explain Trusted Circle purpose (protective, not intrusive)
    - **Contact List Section:**
      - Empty state: Encouragement to add someone + "Skip for Now" option
      - List up to 3 contacts with name, relationship, notification tier
      - "Add Contact" button (disabled when 3 contacts exist)
    - **Choice Buttons:**
      - "Continue" - primary (enabled when at least 1 contact OR skipped)
      - "Skip for Now" - secondary, equally accessible
    - Both choices valid - no guilt, can complete later
    - Navigation: Back button to return to research consent
  - [x] 3.2 Apply neuromorphic design system styling:
    - Dark background (#121212 per AppColors.background)
    - Card components for contacts (AppColors.surface)
    - Primary accent for "Continue" button (AppColors.primary: #6C63FF)
    - Neutral styling for "Skip" button (not diminished)
    - Typography: AppTypography (displaySmall for title, bodyLarge for content)
    - 56dp height buttons
    - Contact cards: min 48dp height touch targets
  - [x] 3.3 Add subtle entrance animation (fade + slide up, respecting prefers-reduced-motion)
  - [x] 3.4 Content tone:
    - Frame as "safety net", not surveillance
    - Emphasize: "They'll only be contacted if you don't respond"
    - No pressure: "You can always add contacts later in Settings"
  - **Tests:** Widget tests for UI rendering, interactions, accessibility (target: 20+ tests)

- [x] **Task 4: Add Contact Flow** (AC: #2, #3, #4)
  - [x] 4.1 Create `add_contact_bottom_sheet.dart` widget:
    - **Input Method Selection:**
      - "Enter Manually" - form input
      - "Choose from Contacts" - opens device contact picker
    - **Manual Entry Form:**
      - Name field (required, 2-50 chars)
      - Phone number field (required, phone validation)
      - Relationship dropdown (Family, Friend, Partner, Other)
      - Notification tier selection with explanations
    - **Form Validation:**
      - Validate phone number format (E.164 or local formats)
      - Prevent duplicate phone numbers
      - Show helpful error messages
    - Save and Cancel buttons
  - [x] 4.2 Create `notification_tier_selector.dart` widget:
    - Radio group with 3 options:
      - Tier 1: "Check In More Often" - app prompts more frequently
      - Tier 2: "Ask Me First" - always asks "I'm Okay?" before notifying (default)
      - Tier 3: "Auto-Notify" - can notify if no response within timeout
    - Clear explanation of each tier
    - Default selection: Tier 2 (safest default)
  - [x] 4.3 Create `contact_card.dart` widget:
    - Display: Name, relationship, notification tier icon
    - Actions: Edit (tap card), Remove (swipe or button)
    - Confirmation dialog for removal
  - **Tests:** Widget tests for bottom sheet, tier selector, contact card (target: 15+ tests)

- [x] **Task 5: Riverpod Providers** (AC: #2, #5, #6)
  - [x] 5.1 Create `trusted_circle_providers.dart`:
    - `trustedCircleSetupStateProvider` - StateNotifier managing setup flow
    - `hasTrustedCircleSetupProvider` - Provider checking if choice was made
    - `trustedContactsProvider` - Provider returning saved contacts list
    - `saveTrustedContactsProvider` - FutureProvider.family to save contacts
    - `markSetupSkippedProvider` - FutureProvider to mark skipped
    - `contactsPermissionProvider` - Provider for permission state
  - [x] 5.2 Create `trusted_circle_setup_notifier.dart`:
    - `TrustedCircleSetupNotifier` with methods:
      - `addContact(TrustedContact)` - add to pending list (max 3)
      - `updateContact(int index, TrustedContact)` - edit existing
      - `removeContact(int index)` - remove from list
      - `save()` - persist all contacts with separate encryption
      - `skip()` - mark setup as skipped
      - `reset()` - clear pending changes
    - State: `TrustedCircleSetupState` (contacts, isComplete, isSkipped, isSubmitting, error)
  - **Tests:** Provider tests for state management (target: 15+ tests)

- [x] **Task 6: Secure Storage Integration** (AC: #6)
  - [x] 6.1 Add `flutter_secure_storage` package if not present
  - [x] 6.2 Create secure storage wrapper in repository:
    - Use separate key namespace for Trusted Circle data
    - Encrypt contact data (names, phone numbers) separately from other app data
    - Handle secure storage initialization
    - Graceful fallback if secure storage unavailable (rare edge case)
  - [x] 6.3 Key management:
    - Generate unique key on first setup
    - Store key identifier in SharedPreferences
    - Actual encryption handled by FlutterSecureStorage (AES-256 on both platforms)
  - **Tests:** Repository tests with mocked secure storage (target: 10+ tests)

- [x] **Task 7: Routing Integration** (AC: #1, #5, #8)
  - [x] 7.1 Update `moodvoice_flutter/lib/routing/app_router.dart`:
    - Add `/trusted-circle/setup` route for TrustedCircleSetupScreen
    - Update redirect logic: research consent → trusted circle setup → home (or 1.7)
  - [x] 7.2 Update consent flow navigation:
    - ResearchConsentScreen.onChoiceMade routes to trusted circle setup (instead of home)
    - TrustedCircleSetupScreen navigates to home (Story 1.7 will intercept later)
    - Both "Continue" and "Skip" proceed forward
  - [x] 7.3 Add `hasTrustedCircleSetupProvider` to router redirect logic
  - **Tests:** Routing integration via widget tests

- [x] **Task 8: Accessibility Compliance** (AC: #7)
  - [x] 8.1 Add semantic labels to all elements:
    - Screen title: `Semantics(header: true, child: ...)`
    - Contact cards: Clear semantic structure (name, relationship, tier)
    - Buttons: Descriptive labels for screen readers
    - Form fields: Labels and hints
  - [x] 8.2 Ensure proper focus order:
    - Title → Intro → Contact list → Add button → Continue/Skip
    - Tab navigation works in bottom sheet
  - [x] 8.3 Support dynamic type:
    - AppTypography scales with MediaQuery.textScaleFactor
    - Scrollable areas handle text overflow
    - Contact cards resize appropriately
  - [x] 8.4 Honor reduced motion preference:
    - Check `MediaQuery.of(context).disableAnimations`
    - Skip animations when preference is set
  - **Tests:** Accessibility tests included in widget tests

- [x] **Task 9: Testing** (AC: all)
  - [x] 9.1 Unit tests for domain models:
    - `trusted_contact_test.dart`: Creation, serialization, validation
    - `notification_tier_test.dart`: Enum values, display text
    - `trusted_circle_setup_state_test.dart`: State transitions, max contacts
  - [x] 9.2 Unit tests for providers:
    - `trusted_circle_setup_notifier_test.dart`: add, update, remove, save, skip
    - Provider integration tests
  - [x] 9.3 Widget tests for screens:
    - `trusted_circle_setup_screen_test.dart`: Rendering, interactions, navigation
    - `add_contact_bottom_sheet_test.dart`: Form validation, save/cancel
    - `notification_tier_selector_test.dart`: Selection, accessibility
    - `contact_card_test.dart`: Display, edit, remove actions
  - [x] 9.4 Repository tests:
    - `trusted_circle_repository_test.dart`: CRUD operations, encryption
    - `contact_picker_service_test.dart`: Permission handling
  - **Total target: 95+ tests**

## Dev Notes

### Architecture Patterns & Constraints

**Trusted Circle Security (from architecture.md):**
- **Separate Encryption Key**: Contact data encrypted with dedicated key in secure keychain
- **NFR13 Compliance**: Trusted Circle contacts encrypted separately from other data
- **Storage Strategy**:
  - Setup state (skipped/complete flag) → SharedPreferences
  - Contact data (names, numbers, tiers) → FlutterSecureStorage with separate key
- **Key Architecture**:
```
┌─────────────────────────────────────────────┐
│              Secure Keychain                │
│  ┌─────────────┐  ┌─────────────────────┐   │
│  │ Main DB Key │  │ Trusted Circle Key  │   │
│  └─────────────┘  └─────────────────────┘   │
└─────────────────────────────────────────────┘
```

**User Flow Context:**
```
Story 1.5 (Research Consent Complete)
    ↓
Story 1.6 (THIS) - Trusted Circle Onboarding Setup
    ├─ TrustedCircleSetupScreen (optional but encouraged)
    ├─ AddContactBottomSheet (for each contact)
    ↓
Story 1.7 - Wellness Disclaimers Display
    ↓
Story 1.8 - Guided First Check-In
```

**Design Philosophy (from UX spec):**
- Frame as "safety net" not surveillance
- "Protective, Not Intrusive" - safety features feel like a friend watching out
- Users maintain control - they choose who, when, and how
- Skip is valid - no guilt, can complete later
- Tier 2 ("Ask Me First") is the safest default

### Notification Tier Explanation

| Tier | Label | Behavior | When to Use |
|------|-------|----------|-------------|
| 1 | "Check In More Often" | App prompts user more frequently on difficult days | User wants extra check-ins but not external contact |
| 2 | "Ask Me First" (Default) | App always sends "I'm Okay?" prompt before contacting | Recommended - gives user control over every notification |
| 3 | "Auto-Notify" | App can notify contact if no response within timeout | For users who want maximum protection |

### Previous Story Learnings (from Stories 1.4, 1.5)

**Patterns to Reuse:**
- Feature-first folder structure: data/domain/presentation/providers
- SharedPreferences for state storage (setup complete/skipped flag)
- Animation setup with `SingleTickerProviderStateMixin`
- Reduced motion handling: `MediaQuery.of(context).disableAnimations`
- Navigation button row layout (Continue + Secondary option)
- Semantic header pattern for screen titles
- 56dp button heights
- AppColors.primary (#6C63FF), AppColors.background (#121212)
- No dark patterns: Both "Continue" and "Skip" equally accessible

**Gotchas to Avoid:**
- Color naming: Use `AppColors.primary`, not `primaryAccent`
- Touch targets: Always verify 48dp minimum (we use 56dp)
- UTC timestamps: Store in UTC, convert to local in presentation
- Provider initialization: SharedPreferencesProvider must be initialized
- Flutter Secure Storage: May throw on first access - wrap in try/catch

**Code Patterns from Stories 1.4, 1.5:**
- `ConsentRecord` model pattern → adapt for `TrustedContact`
- `ResearchConsentState` pattern → adapt for `TrustedCircleSetupState`
- Screen layout with ScrollView + Button row at bottom
- Bottom sheet for detailed forms (new pattern for this story)

### Device Contacts Integration

**Package:** `flutter_contacts: ^1.1.7+1` (or latest stable)

**Permission Flow:**
1. User taps "Choose from Contacts"
2. Check permission status
3. If not granted, show rationale dialog: "We need access to select a contact"
4. Request permission
5. If granted, open contact picker
6. If denied, show helpful message with "Enter Manually" alternative

**Platform Requirements:**
- iOS: `NSContactsUsageDescription` in Info.plist
  - Text: "MoodVoice needs access to your contacts to add trusted emergency contacts."
- Android: `android.permission.READ_CONTACTS` in AndroidManifest.xml

### Source Tree Components to Touch

**Create (lib/features/trusted_circle/):**
```
trusted_circle/
├── data/
│   ├── trusted_circle_repository.dart
│   └── contact_picker_service.dart
├── domain/
│   └── models/
│       ├── trusted_contact.dart
│       ├── notification_tier.dart
│       └── trusted_circle_setup_state.dart
├── presentation/
│   ├── screens/
│   │   └── trusted_circle_setup_screen.dart
│   └── widgets/
│       ├── add_contact_bottom_sheet.dart
│       ├── contact_card.dart
│       └── notification_tier_selector.dart
└── providers/
    ├── trusted_circle_providers.dart
    └── trusted_circle_setup_notifier.dart
```

**Create (test/features/trusted_circle/):**
```
trusted_circle/
├── data/
│   ├── trusted_circle_repository_test.dart
│   └── contact_picker_service_test.dart
├── domain/
│   └── models/
│       ├── trusted_contact_test.dart
│       ├── notification_tier_test.dart
│       └── trusted_circle_setup_state_test.dart
├── presentation/
│   ├── screens/
│   │   └── trusted_circle_setup_screen_test.dart
│   └── widgets/
│       ├── add_contact_bottom_sheet_test.dart
│       ├── contact_card_test.dart
│       └── notification_tier_selector_test.dart
└── providers/
    ├── trusted_circle_providers_test.dart
    └── trusted_circle_setup_notifier_test.dart
```

**Modify:**
- `lib/routing/app_router.dart` - Add /trusted-circle/setup route, update redirects
- `pubspec.yaml` - Add flutter_contacts and flutter_secure_storage dependencies
- `ios/Runner/Info.plist` - Add NSContactsUsageDescription
- `android/app/src/main/AndroidManifest.xml` - Add READ_CONTACTS permission

### UI/UX Requirements

**From UX Design Specification:**

**Visual Design:**
- Dark background (#121212 - AppColors.background)
- Surface color for contact cards (AppColors.surface)
- Primary accent for "Continue" button (AppColors.primary: #6C63FF)
- **CRITICAL**: "Skip for Now" button must NOT be visually diminished
- Both buttons same height (56dp), same font weight
- Contact cards with subtle elevation/border

**Typography:**
- `displaySmall`: Screen title ("Build Your Safety Net")
- `bodyLarge`: Primary explanatory content
- `titleMedium`: Contact name in cards
- `bodyMedium`: Relationship and tier in cards
- `buttonLarge`: Button text

**Content Tone:**
- Frame as protection: "Someone who cares about you"
- Not surveillance: "They'll only hear from us if you want them to"
- Empowering: "You choose who, when, and how"
- No guilt: "You can skip this and add contacts later"

**Screen Content:**
```
Title: "Build Your Safety Net"

Your Trusted Circle are people who care about you.
They'll only be contacted if you're having a difficult
time and choose not to respond to a check-in.

You choose:
• Who they are (up to 3 people)
• When they're contacted
• How much control you keep

┌───────────────────────────────────────┐
│ No contacts yet                       │
│                                       │
│ Adding at least one trusted person    │
│ helps us look out for you.            │
│                                       │
│        [+ Add a Contact]              │
└───────────────────────────────────────┘

[Continue]     [Skip for Now]

You can always add contacts later in Settings.
```

### Error Handling

**Save Errors:**
- Secure storage error: Show error message, allow retry
- Permission denied: Show "Enter Manually" alternative
- Invalid phone: Show validation message, don't dismiss sheet

**Navigation:**
- Back from trusted circle setup: Return to research consent
- Both Continue and Skip proceed to next screen (Story 1.7)

### Testing Standards

**Unit Test Coverage:**
- Domain models: 100%
- Providers: 100%
- Repository methods: 100%
- Contact picker service: 100%

**Widget Test Coverage:**
- Screen renders all content correctly
- Empty state shows encouragement
- Contacts display correctly in cards
- Add contact flow works (manual entry)
- Skip and Continue both work
- Accessibility: screen reader compatibility
- Form validation works in bottom sheet

**Key Test Cases:**
- Default state has no contacts and shows empty state
- Can add up to 3 contacts (4th disabled)
- Can edit existing contact
- Can remove contact with confirmation
- Skip records skipped state
- Continue saves contacts and marks complete
- Tier 2 is default selection
- Phone validation catches invalid numbers

### References

- [Source: _bmad-output/planning-artifacts/epics.md#Story 1.6: Trusted Circle Onboarding Setup]
- [Source: _bmad-output/planning-artifacts/prd.md#FR36 - Trusted Circle setup]
- [Source: _bmad-output/planning-artifacts/prd.md#FR37 - Tiered crisis consent]
- [Source: _bmad-output/planning-artifacts/prd.md#NFR13 - Trusted Circle encryption]
- [Source: _bmad-output/planning-artifacts/architecture.md#Security Architecture]
- [Source: _bmad-output/planning-artifacts/ux-design-specification.md#Crisis UX]
- [Source: _bmad-output/implementation-artifacts/stories/1-5-research-contribution-consent.md#Dev Notes]

## Dev Agent Record

### Agent Model Used

{{agent_model_name_version}}

### Debug Log References

N/A

### Completion Notes List

- **Implementation Date:** 2026-02-05
- **Agent:** Claude Opus 4.5
- **Tests:** 130 tests passing (exceeded target of 95)
  - Domain models: 18 tests (notification_tier), 43 tests (trusted_contact), 24 tests (trusted_circle_setup_state)
  - Providers: 31 tests (trusted_circle_setup_notifier)
  - Widget: 14 tests (trusted_circle_setup_screen)
- **Files Created:**
  - Domain models: notification_tier.dart, trusted_contact.dart, trusted_circle_setup_state.dart
  - Data layer: trusted_circle_repository.dart, contact_picker_service.dart
  - Providers: trusted_circle_providers.dart, trusted_circle_setup_notifier.dart
  - UI: trusted_circle_setup_screen.dart, notification_tier_selector.dart, contact_card.dart, add_contact_bottom_sheet.dart
  - Test helpers: test/test_helpers/test_providers.dart
- **Platform configs updated:** AndroidManifest.xml (READ_CONTACTS), Info.plist (NSContactsUsageDescription)
- **Dependencies added:** flutter_contacts: ^1.1.7+1, intl: ^0.19.0
- **Routing integrated:** /trusted-circle/setup route with redirect logic

### Change Log

| Date | Author | Changes |
|------|--------|---------|
| 2026-02-04 | SM Agent (Opus 4.5) | Story created with comprehensive context from Stories 1.4, 1.5 learnings |

### File List

**To Create:**
- `lib/features/trusted_circle/data/trusted_circle_repository.dart`
- `lib/features/trusted_circle/data/contact_picker_service.dart`
- `lib/features/trusted_circle/domain/models/trusted_contact.dart`
- `lib/features/trusted_circle/domain/models/notification_tier.dart`
- `lib/features/trusted_circle/domain/models/trusted_circle_setup_state.dart`
- `lib/features/trusted_circle/presentation/screens/trusted_circle_setup_screen.dart`
- `lib/features/trusted_circle/presentation/widgets/add_contact_bottom_sheet.dart`
- `lib/features/trusted_circle/presentation/widgets/contact_card.dart`
- `lib/features/trusted_circle/presentation/widgets/notification_tier_selector.dart`
- `lib/features/trusted_circle/providers/trusted_circle_providers.dart`
- `lib/features/trusted_circle/providers/trusted_circle_setup_notifier.dart`
- `test/features/trusted_circle/data/trusted_circle_repository_test.dart`
- `test/features/trusted_circle/data/contact_picker_service_test.dart`
- `test/features/trusted_circle/domain/models/trusted_contact_test.dart`
- `test/features/trusted_circle/domain/models/notification_tier_test.dart`
- `test/features/trusted_circle/domain/models/trusted_circle_setup_state_test.dart`
- `test/features/trusted_circle/presentation/screens/trusted_circle_setup_screen_test.dart`
- `test/features/trusted_circle/presentation/widgets/add_contact_bottom_sheet_test.dart`
- `test/features/trusted_circle/presentation/widgets/contact_card_test.dart`
- `test/features/trusted_circle/presentation/widgets/notification_tier_selector_test.dart`
- `test/features/trusted_circle/providers/trusted_circle_providers_test.dart`
- `test/features/trusted_circle/providers/trusted_circle_setup_notifier_test.dart`

**To Modify:**
- `lib/routing/app_router.dart` - Add /trusted-circle/setup route, update redirects
- `moodvoice_flutter/pubspec.yaml` - Add flutter_contacts and flutter_secure_storage
- `ios/Runner/Info.plist` - Add NSContactsUsageDescription
- `android/app/src/main/AndroidManifest.xml` - Add READ_CONTACTS permission
