---
stepsCompleted: [1, 2, 3, 4, 5, 6, 7, 8]
inputDocuments:
  - '_bmad-output/planning-artifacts/prd.md'
  - '_bmad-output/planning-artifacts/ux-design-specification.md'
workflowType: 'architecture'
lastStep: 8
status: 'complete'
completedAt: '2026-01-28'
project_name: 'moodvoice'
user_name: 'Jez'
date: '2026-01-28'
---

# Architecture Decision Document

_This document builds collaboratively through step-by-step discovery. Sections are appended as we work through each architectural decision together._

## Project Context Analysis

### Requirements Overview

**Functional Requirements:**

63 functional requirements across 8 capability areas, all in MVP scope:

| Capability Area | FR Count | Architectural Implications |
|-----------------|----------|---------------------------|
| Voice Analysis & Emotion Detection | 6 | Core SER engine, dual processing paths (edge/cloud), audio capture pipeline |
| Readiness & Pattern Intelligence | 8 | ML models, time-series data storage, baseline calculation, prediction engine |
| Adaptive Response System | 7 | State machine for tone levels, recommendation engine, external API integrations |
| Safety & Crisis Support | 10 | Escalation state machine, notification service, audit logging, offline-first crisis resources |
| User Onboarding & Consent | 8 | Consent management, tiered permissions, secure preference storage |
| Data & Privacy Management | 8 | Encryption layer, export service, deletion workflows, audit trails |
| Notifications & Engagement | 9 | Push notification service, widget data provider, notification preferences engine |
| Offline & Sync | 7 | Local database, sync engine, conflict resolution, cache management |

**Non-Functional Requirements:**

45 NFRs that will drive architectural decisions:

| Category | Count | Key Constraints |
|----------|-------|-----------------|
| Performance | 6 | 3s emotion detection (cloud), 2s edge, 2s cold start, 100ms UI response |
| Security | 10 | TLS 1.3, AES-256 at rest, short-lived tokens (1hr), voice deletion within 60s |
| Reliability | 7 | 99.5% API uptime, 99.9% crisis resource availability, graceful degradation |
| Scalability | 4 | 100K DAU launch, 1M DAU without architecture changes |
| Accessibility | 7 | WCAG 2.1 AA, 44x44pt touch targets, screen reader support, speech diversity |
| Integration | 6 | Spotify/Apple Music OAuth, dual SMS providers, FCM/APNs |
| Compliance | 5 | GDPR, CCPA, BIPA, HIPAA-compatible architecture |

**Scale & Complexity:**

- Primary domain: Mobile (Flutter cross-platform iOS/Android)
- Complexity level: HIGH
- Estimated architectural components: 12-15 major components

### Technical Constraints & Dependencies

**Platform Constraints:**
- Flutter framework with iOS 14+ and Android 8.0+ minimum
- Foreground-only voice processing (no background audio capture)
- Platform-specific widgets (WidgetKit for iOS, Glance for Android)
- Native platform channels likely needed for advanced audio features

**Technology Dependencies:**
- On-device ML: TFLite for edge emotion detection
- Audio capture: flutter_sound or record package
- Local storage: Hive or SQLite with encryption
- State management: TBD (Riverpod/Bloc recommended in PRD)

**External Service Dependencies:**
- Cloud SER processing service (to be determined)
- SMS delivery providers (primary + fallback for Trusted Circle)
- Push notification services (FCM, APNs)
- Music streaming APIs (Spotify, Apple Music) for recommendations

**Regulatory Constraints:**
- BIPA compliance requires explicit written consent before voice capture
- GDPR/CCPA require data portability and deletion capabilities
- HIPAA-compatible architecture even if not legally required (future-proofing)
- Crisis features require careful liability boundary documentation

### Cross-Cutting Concerns Identified

1. **Security & Encryption**
   - Voice data encryption (transit and rest)
   - Emotional data protection
   - Trusted Circle contact encryption (separate from other data)
   - Short-lived authentication tokens

2. **Privacy & Consent Management**
   - Biometric consent flow (before first capture)
   - Processing preference (edge vs cloud)
   - Research contribution opt-in
   - Consent withdrawal mechanisms

3. **Offline Capability**
   - 7-day local cache for history browsing
   - Crisis resources always cached
   - Sync queue for reconnection
   - Graceful degradation indicators

4. **Accessibility**
   - WCAG 2.1 AA compliance throughout
   - Screen reader compatibility
   - Voice input works with speech variations
   - Multiple modalities for crisis access

5. **Audit & Compliance**
   - Crisis event logging (90-day retention)
   - Delivery confirmation for Trusted Circle
   - No PII in analytics pipeline
   - Data export in standard formats

6. **Adaptive Systems**
   - Tone state machine (Standard → Neutral → Clinical)
   - Visual intensity matching tone
   - Recommendation intensity based on capacity
   - User override options for all adaptive features

7. **Notification Orchestration**
   - Quiet hours respect (except crisis)
   - Frequency caps enforcement
   - Multi-channel delivery (push + SMS)
   - Retry logic with fallback providers

## Starter Template Evaluation

### Primary Technology Domain

**Mobile (Flutter cross-platform)** with **self-hosted Dart backend** based on project requirements analysis.

The full-stack Dart approach (Flutter + Serverpod) provides maximum maintainability by using a single language across the entire stack, enabling code sharing, type-safe APIs, and unified tooling.

### Starter Options Considered

| Option | Strengths | Considerations |
|--------|-----------|----------------|
| **Serverpod (Full-stack)** | Complete solution: ORM, auth, caching, type-safe client generation, same language as Flutter | Requires Docker + PostgreSQL + Redis |
| **Flutter + Dart Frog** | Lightweight, fast setup, good for simple REST APIs | Manual serialization, no ORM, separate DB setup |
| **Flutter + Node.js/Python backend** | Mature ecosystems, many libraries | Different languages, context-switching, separate teams |
| **Flutter + Firebase/Supabase** | Fast to start, managed infrastructure | Vendor lock-in, less control, not self-hosted |

### Selected Starter: Serverpod

**Rationale for Selection:**

1. **Single Language (Dart)** - Same language for frontend and backend reduces cognitive load and enables code sharing
2. **Type-Safe API Generation** - Client code auto-generated from server endpoints eliminates API drift
3. **Built-in ORM** - PostgreSQL with migrations, relationships, and query builder suits MoodVoice's complex data model
4. **Self-Hosted** - Runs anywhere Dart runs, no vendor lock-in (aligns with privacy requirements)
5. **Active Development** - Serverpod 3 "Industrial" release with 80+ new features, strong community
6. **Future-Ready** - Built-in vector database support for pattern intelligence features

**Initialization Command:**

```bash
# Install Serverpod CLI
dart pub global activate serverpod_cli

# Create project (generates server, client, and Flutter app)
serverpod create moodvoice

# Start infrastructure (PostgreSQL + Redis)
cd moodvoice/moodvoice_server
docker compose up --build --detach

# Apply migrations and start server
dart bin/main.dart --apply-migrations
```

### Architectural Decisions Provided by Starter

**Language & Runtime:**
- Dart 3.x for both client and server
- Flutter for cross-platform mobile (iOS/Android)
- Type-safe code generation throughout

**Project Structure:**
- `moodvoice_server/` - Server-side code, endpoints, database models
- `moodvoice_client/` - Auto-generated client library for API calls
- `moodvoice_flutter/` - Flutter app, pre-configured to connect to server

**Database & ORM:**
- PostgreSQL with Serverpod ORM
- YAML-based model definitions
- Automatic migration generation
- Relationship support (one-to-many, many-to-many)

**Infrastructure:**
- Docker Compose for local development
- PostgreSQL for persistent storage
- Redis for caching and session management

**Authentication:**
- Built-in auth module (email, Google, Apple, Firebase)
- Session management included
- Extensible for custom auth flows

### Additional Technology Decisions (Beyond Starter)

These decisions complement the Serverpod foundation:

| Concern | Decision | Rationale |
|---------|----------|-----------|
| **State Management** | Riverpod 3 | Less boilerplate, excellent testing, modern @riverpod macro |
| **Local Storage** | Drift (SQLite) + encryption | Type-safe queries, migrations, relationships for offline emotional data |
| **Routing** | GoRouter | Declarative, deep linking support, works well with Riverpod |
| **Audio Capture** | record package | Active maintenance, simpler API than flutter_sound |
| **On-device ML** | tflite_flutter | TensorFlow Lite for edge emotion detection |
| **Design System** | Custom (no Material/Cupertino) | Per UX spec - neuromorphic, dark-first, brand differentiation |

**Note:** Project initialization using these commands should be the first implementation story.

## Core Architectural Decisions

### Decision Priority Analysis

**Critical Decisions (Block Implementation):**
- Local encryption strategy (SQLCipher) - Required for BIPA/GDPR compliance
- Biometric consent storage (Dual) - Must exist before voice capture
- Voice processing architecture (Separate pipelines) - Core feature foundation
- SMS provider setup (Twilio + MessageBird) - Required for Trusted Circle

**Important Decisions (Shape Architecture):**
- Sync conflict resolution (Merge strategy) - Affects data integrity
- Trusted Circle encryption (Separate key) - Security isolation
- Push notification service (Firebase) - User engagement path
- Hosting platform (Fly.io) - Deployment foundation

**Deferred Decisions (Post-MVP):**
- WebSocket real-time features - Can add for Buddy Mode later
- Full music API OAuth - Deep linking sufficient for MVP
- Cold storage archival - 90-day PostgreSQL sufficient initially

### Data Architecture

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Local Database Encryption** | SQLCipher | Industry standard for mobile apps with sensitive data; banking-grade encryption for emotional/biometric data |
| **Sync Conflict Resolution** | Merge Strategy | Check-ins are append-only (never lose emotional data), settings use server-wins; preserves user's emotional history |
| **Voice Processing** | Separate Pipelines | Edge path (TFLite) and cloud path are independent; simpler to test, maintain, and debug each path |

**Data Flow:**
```
Voice Check-in → User Preference Check
                      ↓
         ┌───────────┴───────────┐
         ↓                       ↓
    Edge Pipeline           Cloud Pipeline
    (tflite_flutter)        (Serverpod API)
         ↓                       ↓
    Local Results           Remote Results
         ↓                       ↓
         └───────────┬───────────┘
                     ↓
              Drift (SQLCipher)
                     ↓
              Sync to Server
```

### Authentication & Security

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Biometric Consent Storage** | Dual Storage | Server record for compliance audits + local cache for offline operation; defensible and functional |
| **Trusted Circle Encryption** | Separate Encryption Key | Contacts in same Drift DB but with dedicated key in secure keychain; isolation without offline risk |
| **Crisis Audit Logging** | Dual Logging | Local log for user transparency + server log for liability protection; 90-day retention on server |

**Security Architecture:**
```
┌─────────────────────────────────────────────┐
│              Secure Keychain                │
│  ┌─────────────┐  ┌─────────────────────┐   │
│  │ Main DB Key │  │ Trusted Circle Key  │   │
│  └─────────────┘  └─────────────────────┘   │
└─────────────────────────────────────────────┘
                    ↓
┌─────────────────────────────────────────────┐
│         Drift Database (SQLCipher)          │
│  ┌──────────────────┐  ┌─────────────────┐  │
│  │ Emotional Data   │  │ Trusted Circle  │  │
│  │ Check-ins        │  │ (Separate Key)  │  │
│  │ Patterns         │  │                 │  │
│  │ Consent Records  │  │                 │  │
│  └──────────────────┘  └─────────────────┘  │
└─────────────────────────────────────────────┘
```

### API & Communication Patterns

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **SMS Providers** | Twilio (primary) + MessageBird (fallback) | Two independent providers for Trusted Circle reliability; critical safety feature needs redundancy |
| **Real-Time Communication** | Push Notifications Only | FCM/APNs sufficient for crisis check-ins; WebSockets deferred until Buddy Mode needed |
| **Push Service** | Firebase (FCM) | Single integration handles both iOS and Android; simpler than direct APNs + FCM |
| **Music Integration** | Deep Linking Only | Generate playlist URLs, open in native apps; avoids OAuth complexity for two music services |

**Notification Flow:**
```
Crisis Detection → Escalation Engine
                        ↓
              "I'm Okay" Check (Push)
                        ↓
         ┌──────── Response? ────────┐
         ↓                           ↓
       Yes (OK)                  No (Timeout)
         ↓                           ↓
    Log & Continue            Trusted Circle Alert
                                     ↓
                          ┌─────────┴─────────┐
                          ↓                   ↓
                    Twilio (SMS)        MessageBird
                     (Primary)           (Fallback)
```

### Infrastructure & Deployment

| Decision | Choice | Rationale |
|----------|--------|-----------|
| **Hosting** | Fly.io | Edge deployment for low latency, simple scaling, Docker-based; good balance of control and convenience |
| **CI/CD** | GitHub Actions | Industry standard, vast ecosystem, good mobile build support with Fastlane |
| **Monitoring** | Sentry + Grafana Cloud | Sentry for Flutter crash reporting, Grafana for infrastructure metrics; best-in-class without self-hosting |
| **Scaling Strategy** | Auto-scaling | Fly.io handles horizontal scaling; Serverpod is stateless-friendly with Redis sessions |

**Deployment Architecture:**
```
┌─────────────────────────────────────────────────────────┐
│                      Fly.io Edge                        │
│  ┌─────────────┐  ┌─────────────┐  ┌─────────────┐     │
│  │  Region A   │  │  Region B   │  │  Region C   │     │
│  │  Serverpod  │  │  Serverpod  │  │  Serverpod  │     │
│  └─────────────┘  └─────────────┘  └─────────────┘     │
└─────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────┐
│                   Managed Services                       │
│  ┌─────────────────┐  ┌─────────────────────────────┐   │
│  │   PostgreSQL    │  │          Redis              │   │
│  │  (Fly Postgres) │  │    (Fly Redis / Upstash)    │   │
│  └─────────────────┘  └─────────────────────────────┘   │
└─────────────────────────────────────────────────────────┘
                          ↓
┌─────────────────────────────────────────────────────────┐
│                  External Services                       │
│  ┌────────┐ ┌───────────┐ ┌────────┐ ┌───────────────┐  │
│  │ Twilio │ │MessageBird│ │Firebase│ │ Sentry/Grafana│  │
│  └────────┘ └───────────┘ └────────┘ └───────────────┘  │
└─────────────────────────────────────────────────────────┘
```

### Decision Impact Analysis

**Implementation Sequence:**
1. Project initialization (Serverpod + Flutter scaffold)
2. SQLCipher integration with Drift
3. Biometric consent flow + dual storage
4. Voice capture + edge processing pipeline
5. Cloud processing pipeline
6. Trusted Circle with separate encryption
7. SMS provider integration (Twilio, then MessageBird)
8. Push notification setup (Firebase)
9. Crisis detection + audit logging
10. Fly.io deployment + CI/CD
11. Monitoring integration (Sentry + Grafana)

**Cross-Component Dependencies:**
- Consent storage must exist before voice capture can be enabled
- SQLCipher setup blocks all local data storage
- Trusted Circle encryption depends on keychain integration
- SMS providers must be configured before crisis escalation works
- Push notifications required for "I'm Okay" check flow

## Implementation Patterns & Consistency Rules

### Pattern Categories Defined

**Critical Conflict Points Identified:** 20 areas where AI agents could make different choices - all now standardized.

### Naming Patterns

**Database Naming (Server - PostgreSQL/Serverpod):**
| Element | Convention | Example |
|---------|------------|---------|
| Tables | snake_case plural | `check_ins`, `trusted_circles`, `crisis_events` |
| Columns | snake_case | `readiness_score`, `created_at`, `user_id` |
| Foreign keys | snake_case with _id | `user_id`, `check_in_id` |
| Indexes | idx_table_column | `idx_check_ins_user_id` |

**Database Naming (Local - Drift/SQLCipher):**
- Mirror server naming exactly for sync consistency
- Tables: `check_ins`, `trusted_circles`, `consent_records`
- Columns: Same snake_case as server

**File Naming (Flutter):**
| Element | Convention | Example |
|---------|------------|---------|
| Dart files | snake_case | `readiness_score_widget.dart`, `check_in_provider.dart` |
| Directories | snake_case | `check_in/`, `trusted_circle/` |
| Test files | snake_case_test | `check_in_provider_test.dart` |

**Riverpod Provider Naming:**
| Element | Convention | Example |
|---------|------------|---------|
| Provider variable | camelCase + Provider | `checkInHistoryProvider`, `readinessScoreProvider` |
| Notifier class | PascalCase + Notifier | `CheckInHistoryNotifier`, `ReadinessScoreNotifier` |
| State class | PascalCase (if custom) | Use `AsyncValue<T>` by default |

### Structure Patterns

**Project Organization (Feature-First):**
```
lib/
├── core/                       # Shared across features
│   ├── constants/
│   ├── extensions/
│   ├── services/               # Logger, connectivity, etc.
│   ├── theme/                  # Design tokens, colors, typography
│   ├── utils/
│   └── widgets/                # Shared UI components
├── features/
│   ├── check_in/
│   │   ├── data/               # Repositories, data sources
│   │   ├── domain/             # Models, use cases
│   │   ├── presentation/       # Widgets, screens
│   │   └── providers/          # Riverpod providers
│   ├── readiness/
│   ├── patterns/
│   ├── crisis/
│   ├── trusted_circle/
│   ├── onboarding/
│   ├── settings/
│   └── export/
├── routing/                    # GoRouter configuration
└── main.dart

test/
├── core/
├── features/
│   ├── check_in/
│   │   ├── data/
│   │   ├── domain/
│   │   ├── presentation/
│   │   └── providers/
│   └── ...
└── test_utils/                 # Shared test helpers
```

**Feature Folder Structure:**
```
features/check_in/
├── data/
│   ├── check_in_repository.dart
│   ├── check_in_local_data_source.dart
│   └── check_in_remote_data_source.dart
├── domain/
│   ├── models/
│   │   └── check_in.dart
│   └── use_cases/
│       └── perform_check_in.dart
├── presentation/
│   ├── screens/
│   │   └── check_in_screen.dart
│   └── widgets/
│       ├── voice_capture_widget.dart
│       └── readiness_display.dart
└── providers/
    ├── check_in_providers.dart
    └── voice_analysis_provider.dart
```

### Format Patterns

**API Response Format:**
- Use Serverpod's direct return pattern
- Return typed objects directly from endpoints
- No wrapper classes needed

```dart
// Good - Direct return
Future<CheckInResult> performCheckIn(Session session, VoiceData data) async {
  // Process and return directly
  return CheckInResult(score: 7, emotion: detected);
}

// Avoid - Unnecessary wrapper
Future<ApiResponse<CheckInResult>> performCheckIn(...) // Don't do this
```

**Error Response Structure:**
```dart
// Custom exception extending Serverpod's SerializableException
class AppException extends SerializableException {
  final String code;
  final String message;
  final Map<String, dynamic>? details;

  AppException({
    required this.code,
    required this.message,
    this.details,
  });
}

// Specific exceptions
class ConsentRequiredException extends AppException {
  ConsentRequiredException() : super(
    code: 'consent_required',
    message: 'Voice consent must be granted before check-in',
  );
}

class CrisisDetectedException extends AppException {
  CrisisDetectedException({required String severity}) : super(
    code: 'crisis_detected',
    message: 'Crisis indicators detected',
    details: {'severity': severity},
  );
}
```

**Date/Time Format:**
| Context | Format | Example |
|---------|--------|---------|
| Storage (DB) | UTC timestamp | `2026-01-28T14:30:00Z` |
| API transmission | ISO 8601 UTC | `2026-01-28T14:30:00.000Z` |
| Display | Local time | Convert using `toLocal()` only in UI |
| Drift columns | `DateTime` (stored as UTC int) | Drift handles conversion |

**JSON Field Naming:**
- Use camelCase (Serverpod default)
- Example: `readinessScore`, `checkInTime`, `trustedCircleId`

### Communication Patterns

**State Management (Riverpod AsyncValue):**
```dart
// Provider definition
@riverpod
class CheckInHistory extends _$CheckInHistory {
  @override
  Future<List<CheckIn>> build() async {
    return ref.read(checkInRepositoryProvider).getHistory();
  }

  Future<void> refresh() async {
    state = const AsyncValue.loading();
    state = await AsyncGuard(() => ref.read(checkInRepositoryProvider).getHistory());
  }
}

// UI consumption - always use .when()
checkInHistoryProvider.when(
  data: (history) => CheckInList(history: history),
  loading: () => const LoadingIndicator(),
  error: (error, stack) => ErrorDisplay(error: error),
)
```

**Event Naming (Analytics):**
| Event | Name | Properties |
|-------|------|------------|
| Check-in completed | `check_in.completed` | `score`, `processing_type`, `duration_ms` |
| Crisis detected | `crisis.detected` | `severity`, `escalation_level` |
| Trusted Circle alert sent | `trusted_circle.alert_sent` | `contact_count`, `delivery_method` |
| Consent granted | `consent.granted` | `consent_type`, `processing_preference` |

**Logging Service:**
```dart
abstract class LoggerService {
  void debug(String message, {Map<String, dynamic>? context});
  void info(String message, {Map<String, dynamic>? context});
  void warning(String message, {Map<String, dynamic>? context});
  void error(String message, {Object? error, StackTrace? stackTrace});
  void critical(String message, {Map<String, dynamic>? context}); // Crisis/audit events
}

// Implementation routes to console (debug) or Sentry (production)
```

**Logging Level Usage:**
| Level | When to Use | Example |
|-------|-------------|---------|
| debug | Development only | `debug('Voice buffer: ${buffer.length} bytes')` |
| info | Normal operations | `info('Check-in completed', context: {'score': 7})` |
| warning | Unexpected but handled | `warning('SMS delivery delayed, using fallback')` |
| error | Failures | `error('Cloud processing failed', error: e)` |
| critical | Crisis/security events | `critical('Crisis detected', context: {'userId': id})` |

### Process Patterns

**Error Handling (Provider-Level):**
```dart
// Providers catch and expose errors via AsyncValue
@riverpod
class PerformCheckIn extends _$PerformCheckIn {
  @override
  Future<CheckInResult?> build() async => null;

  Future<void> execute(VoiceData data) async {
    state = const AsyncValue.loading();
    state = await AsyncValue.guard(() async {
      return ref.read(checkInRepositoryProvider).performCheckIn(data);
    });
  }
}

// UI handles all states consistently
performCheckInProvider.when(
  data: (result) => result != null ? ResultScreen(result) : CheckInPrompt(),
  loading: () => const ProcessingOverlay(), // Global overlay for mutations
  error: (e, _) => ErrorSnackbar(message: _mapErrorMessage(e)),
)
```

**Loading State (Hybrid Pattern):**
```dart
// AsyncValue for data fetching (granular)
final historyAsync = ref.watch(checkInHistoryProvider);

// Global overlay for mutations (blocking)
final isMutating = ref.watch(globalMutationProvider);

return Stack(
  children: [
    // Main content uses AsyncValue
    historyAsync.when(...),
    // Overlay for mutations
    if (isMutating) const BlockingLoadingOverlay(),
  ],
);
```

**Offline Queue Pattern:**
```dart
// Operations queue locally when offline
class SyncQueue {
  Future<void> enqueue(SyncOperation operation) async {
    await _localQueue.add(operation);
    _attemptSync(); // Try immediately if online
  }

  Future<void> processQueue() async {
    // Called when connectivity restored
    final pending = await _localQueue.getAll();
    for (final op in pending) {
      try {
        await _execute(op);
        await _localQueue.remove(op.id);
      } catch (e) {
        // Retry logic with backoff
      }
    }
  }
}
```

**Validation Pattern (Multi-Layer):**
```dart
// Layer 1: UI validation (immediate feedback)
TextFormField(
  validator: (value) => value?.isEmpty ?? true ? 'Required' : null,
)

// Layer 2: Domain validation (business rules)
class PerformCheckInUseCase {
  Result<CheckInResult, ValidationError> execute(VoiceData data) {
    if (!_consentService.hasValidConsent()) {
      return Failure(ValidationError.consentRequired);
    }
    if (data.durationMs < minDurationMs) {
      return Failure(ValidationError.tooShort);
    }
    // ... proceed with check-in
  }
}

// Layer 3: Server validation (security-critical)
Future<CheckInResult> performCheckIn(Session session, VoiceData data) async {
  // Verify consent exists in DB (can't trust client)
  final consent = await Consent.db.findFirstRow(session, where: ...);
  if (consent == null) throw ConsentRequiredException();
  // ... proceed
}
```

### Enforcement Guidelines

**All AI Agents MUST:**
1. Follow naming conventions exactly - no variations (e.g., `check_ins` not `checkIns` for tables)
2. Place new features in `lib/features/{feature_name}/` with standard subfolders
3. Use `AsyncValue.when()` for all async state in UI - never manual loading booleans
4. Log crisis events at `critical` level with required context
5. Validate consent server-side before any voice processing
6. Store all timestamps in UTC, convert to local only in presentation layer
7. Use the custom `AppException` hierarchy for all API errors

**Pattern Verification:**
- PR reviews should check naming conventions
- Linting rules enforce file naming (dart_code_metrics)
- Integration tests verify error response structure
- Audit log tests verify crisis events are logged correctly

**Pattern Updates:**
- Propose changes via architecture decision record (ADR)
- Update this document before implementing new patterns
- Existing code should be migrated when patterns change

## Project Structure & Boundaries

### Complete Project Directory Structure

```
moodvoice/
├── README.md
├── .gitignore
├── .github/
│   └── workflows/
│       ├── ci.yml                    # Build, test, lint
│       ├── deploy-staging.yml        # Deploy to Fly.io staging
│       └── deploy-production.yml     # Deploy to Fly.io production
│
├── moodvoice_server/                 # Serverpod backend
│   ├── pubspec.yaml
│   ├── analysis_options.yaml
│   ├── config/
│   │   ├── development.yaml
│   │   ├── staging.yaml
│   │   └── production.yaml
│   ├── docker-compose.yaml           # PostgreSQL + Redis local
│   ├── Dockerfile                    # Production container
│   ├── fly.toml                      # Fly.io configuration
│   │
│   ├── lib/
│   │   ├── server.dart               # Server entry point
│   │   │
│   │   ├── src/
│   │   │   ├── endpoints/            # API endpoints (auto-generates client)
│   │   │   │   ├── check_in_endpoint.dart
│   │   │   │   ├── readiness_endpoint.dart
│   │   │   │   ├── patterns_endpoint.dart
│   │   │   │   ├── crisis_endpoint.dart
│   │   │   │   ├── consent_endpoint.dart
│   │   │   │   ├── trusted_circle_endpoint.dart
│   │   │   │   ├── export_endpoint.dart
│   │   │   │   ├── settings_endpoint.dart
│   │   │   │   └── notifications_endpoint.dart
│   │   │   │
│   │   │   ├── services/             # Business logic services
│   │   │   │   ├── emotion_detection_service.dart
│   │   │   │   ├── readiness_calculator_service.dart
│   │   │   │   ├── pattern_analysis_service.dart
│   │   │   │   ├── crisis_detection_service.dart
│   │   │   │   ├── escalation_service.dart
│   │   │   │   ├── consent_service.dart
│   │   │   │   ├── notification_service.dart
│   │   │   │   ├── sms_service.dart
│   │   │   │   ├── push_service.dart
│   │   │   │   ├── export_service.dart
│   │   │   │   └── audit_log_service.dart
│   │   │   │
│   │   │   ├── integrations/         # External service integrations
│   │   │   │   ├── twilio/
│   │   │   │   │   └── twilio_client.dart
│   │   │   │   ├── messagebird/
│   │   │   │   │   └── messagebird_client.dart
│   │   │   │   ├── firebase/
│   │   │   │   │   └── fcm_client.dart
│   │   │   │   └── music/
│   │   │   │       ├── spotify_deeplink.dart
│   │   │   │       └── apple_music_deeplink.dart
│   │   │   │
│   │   │   ├── exceptions/           # Custom exceptions
│   │   │   │   ├── app_exception.dart
│   │   │   │   ├── consent_required_exception.dart
│   │   │   │   ├── crisis_detected_exception.dart
│   │   │   │   └── validation_exception.dart
│   │   │   │
│   │   │   └── utils/
│   │   │       ├── encryption_utils.dart
│   │   │       └── date_utils.dart
│   │   │
│   │   └── protocol/                 # Serverpod model definitions (YAML)
│   │       ├── check_in.yaml
│   │       ├── check_in_result.yaml
│   │       ├── emotion.yaml
│   │       ├── readiness_score.yaml
│   │       ├── pattern.yaml
│   │       ├── crisis_event.yaml
│   │       ├── consent.yaml
│   │       ├── trusted_contact.yaml
│   │       ├── notification_preference.yaml
│   │       ├── user_settings.yaml
│   │       └── audit_log.yaml
│   │
│   ├── migrations/                   # PostgreSQL migrations
│   │
│   └── test/
│       ├── unit/
│       │   ├── services/
│       │   └── utils/
│       └── integration/
│           ├── endpoints/
│           └── services/
│
├── moodvoice_client/                 # Auto-generated client library
│   ├── pubspec.yaml
│   └── lib/
│       └── src/
│           └── protocol/             # Generated from server models
│
└── moodvoice_flutter/                # Flutter mobile app
    ├── pubspec.yaml
    ├── analysis_options.yaml
    ├── build.yaml                    # Build runner config (Riverpod, Drift)
    │
    ├── lib/
    │   ├── main.dart                 # App entry point
    │   ├── app.dart                  # MaterialApp configuration
    │   │
    │   ├── core/                     # Shared across all features
    │   │   ├── constants/
    │   │   ├── database/             # Drift/SQLCipher setup
    │   │   │   ├── app_database.dart
    │   │   │   ├── tables/
    │   │   │   └── daos/
    │   │   ├── extensions/
    │   │   ├── services/
    │   │   │   ├── logger_service.dart
    │   │   │   ├── connectivity_service.dart
    │   │   │   ├── secure_storage_service.dart
    │   │   │   ├── sync_service.dart
    │   │   │   ├── analytics_service.dart
    │   │   │   └── audio_capture_service.dart
    │   │   ├── theme/
    │   │   │   ├── app_theme.dart
    │   │   │   ├── app_colors.dart
    │   │   │   ├── app_typography.dart
    │   │   │   └── tone_themes/
    │   │   ├── utils/
    │   │   └── widgets/
    │   │
    │   ├── features/
    │   │   ├── check_in/             # Voice Analysis & Emotion Detection
    │   │   │   ├── data/
    │   │   │   ├── domain/
    │   │   │   ├── presentation/
    │   │   │   └── providers/
    │   │   ├── readiness/            # Readiness Score
    │   │   ├── patterns/             # Pattern Intelligence
    │   │   ├── adaptive/             # Adaptive Response System
    │   │   ├── crisis/               # Safety & Crisis Support
    │   │   ├── trusted_circle/       # Trusted Circle Management
    │   │   ├── onboarding/           # User Onboarding
    │   │   ├── consent/              # Consent Management
    │   │   ├── settings/             # User Settings & Privacy
    │   │   ├── export/               # Data Export & Deletion
    │   │   ├── notifications/        # Notifications & Engagement
    │   │   └── home/                 # Home/Dashboard
    │   │
    │   ├── routing/
    │   │   ├── app_router.dart
    │   │   ├── routes.dart
    │   │   └── guards/
    │   │
    │   └── ml/                       # On-device ML (TFLite)
    │       ├── emotion_detector.dart
    │       ├── models/
    │       └── preprocessors/
    │
    ├── test/
    │   ├── core/
    │   ├── features/
    │   ├── integration/
    │   └── test_utils/
    │
    ├── ios/
    │   └── MoodVoiceWidget/          # iOS WidgetKit extension
    │
    ├── android/
    │   └── widget/                   # Android Glance widget
    │
    └── assets/
        ├── images/
        ├── icons/
        ├── fonts/
        └── crisis_resources/
```

### Architectural Boundaries

**API Boundaries (Serverpod Endpoints):**

| Endpoint | Responsibility | Auth Required |
|----------|----------------|---------------|
| `/check_in` | Voice processing, emotion detection | Yes |
| `/readiness` | Score calculation, baseline management | Yes |
| `/patterns` | Pattern analysis, predictions | Yes |
| `/crisis` | Crisis detection, escalation triggers | Yes |
| `/consent` | Consent management, processing preferences | Yes |
| `/trusted_circle` | Contact management, alert sending | Yes |
| `/export` | Data export (PDF/CSV) | Yes |
| `/settings` | User preferences, notification settings | Yes |
| `/notifications` | Push token registration, preferences | Yes |

**Component Boundaries (Flutter):**

| Boundary | Allowed Dependencies | Communication |
|----------|---------------------|---------------|
| `features/*` | Can depend on `core/`, cannot depend on other features | Via providers or navigation |
| `core/services/` | No feature dependencies | Injected via Riverpod |
| `core/widgets/` | No feature dependencies | Props only |
| `core/database/` | No feature dependencies | DAOs injected via Riverpod |
| `routing/` | Can reference feature screens | GoRouter configuration |

**Data Boundaries:**

| Layer | Responsibility | Data Flow |
|-------|----------------|-----------|
| Presentation | UI, user interaction | Reads from providers |
| Providers | State management, orchestration | Calls use cases/repositories |
| Domain | Business logic, validation | Pure Dart, no dependencies |
| Data | Repository implementation | Calls local (Drift) or remote (Serverpod client) |

### Requirements to Structure Mapping

**Feature/Epic Mapping:**

| PRD Capability | Feature Module | Key Files |
|----------------|----------------|-----------|
| Voice Analysis & Emotion Detection (FR 1.1-1.6) | `features/check_in/` | `voice_capture_widget.dart`, `edge_processing_provider.dart` |
| Readiness Score (FR 2.1-2.4) | `features/readiness/` | `readiness_score.dart`, `calculate_readiness.dart` |
| Pattern Intelligence (FR 2.5-2.8) | `features/patterns/` | `pattern_chart.dart`, `predict_recovery.dart` |
| Adaptive Tone (FR 3.1-3.4) | `features/adaptive/` | `tone_level.dart`, `tone_themes/` |
| Recommendations (FR 3.5-3.7) | `features/adaptive/` | `recommendation_card.dart`, `music_suggestion.dart` |
| Crisis Detection (FR 4.1-4.4) | `features/crisis/` | `detect_crisis.dart`, `crisis_banner.dart` |
| Escalation (FR 4.5-4.7) | `features/crisis/` | `escalation_provider.dart`, `im_okay_screen.dart` |
| Trusted Circle (FR 4.8-4.10) | `features/trusted_circle/` | `send_alert.dart`, `contact_card.dart` |
| Onboarding (FR 5.1-5.4) | `features/onboarding/` | `welcome_screen.dart`, `permission_request_screen.dart` |
| Consent (FR 5.5-5.8) | `features/consent/` | `consent_screen.dart`, `grant_consent.dart` |
| Privacy (FR 6.1-6.4) | `features/settings/` | `privacy_screen.dart` |
| Data Export (FR 6.5-6.8) | `features/export/` | `export_data.dart`, `export_progress.dart` |
| Notifications (FR 7.1-7.5) | `features/notifications/` | `notification_handler.dart` |
| Widgets (FR 7.6-7.9) | iOS/Android widget extensions | `MoodVoiceWidget.swift`, `MoodVoiceWidget.kt` |
| Offline/Sync (FR 8.1-8.7) | `core/services/` | `sync_service.dart`, `sync_queue_table.dart` |

**Cross-Cutting Concerns:**

| Concern | Location | Key Files |
|---------|----------|-----------|
| Encryption (SQLCipher) | `core/database/` | `app_database.dart` |
| Secure Storage (Keys) | `core/services/` | `secure_storage_service.dart` |
| Logging | `core/services/` | `logger_service.dart` |
| Connectivity | `core/services/` | `connectivity_service.dart` |
| Analytics | `core/services/` | `analytics_service.dart` |
| Theme/Adaptive UI | `core/theme/` | `app_theme.dart`, `tone_themes/` |
| Shared Widgets | `core/widgets/` | `buttons/`, `cards/`, `indicators/` |

### Integration Points

**Internal Communication:**

```
┌─────────────────────────────────────────────────────────────┐
│                    Flutter App (Riverpod)                   │
├─────────────────────────────────────────────────────────────┤
│  Presentation Layer                                         │
│  └── Watches providers, triggers actions                    │
│           ↓ (ref.watch / ref.read)                          │
├─────────────────────────────────────────────────────────────┤
│  Provider Layer                                             │
│  └── Orchestrates use cases, manages state                  │
│           ↓ (dependency injection)                          │
├─────────────────────────────────────────────────────────────┤
│  Domain Layer                                               │
│  └── Business logic, validation                             │
│           ↓ (calls repositories)                            │
├─────────────────────────────────────────────────────────────┤
│  Data Layer                                                 │
│  └── Repository pattern                                     │
│           ↓                      ↓                          │
│    Local Data Source      Remote Data Source                │
│    (Drift/SQLCipher)      (Serverpod Client)                │
└─────────────────────────────────────────────────────────────┘
```

**External Integrations:**

| Service | Integration Point | Configuration |
|---------|-------------------|---------------|
| Serverpod API | `moodvoice_client` package | Auto-generated from endpoints |
| Twilio SMS | `moodvoice_server/integrations/twilio/` | Environment variables |
| MessageBird SMS | `moodvoice_server/integrations/messagebird/` | Environment variables |
| Firebase (FCM) | `moodvoice_server/integrations/firebase/` | Service account JSON |
| Sentry | `core/services/logger_service.dart` | DSN in environment |
| Spotify | `moodvoice_server/integrations/music/` | Deep link generation only |
| Apple Music | `moodvoice_server/integrations/music/` | Deep link generation only |

### Development Workflow Integration

**Local Development:**
```bash
# Terminal 1: Start infrastructure
cd moodvoice_server && docker compose up

# Terminal 2: Start Serverpod server
cd moodvoice_server && dart bin/main.dart

# Terminal 3: Run Flutter app
cd moodvoice_flutter && flutter run
```

**Code Generation:**
```bash
# After changing models or providers
cd moodvoice_flutter && dart run build_runner build

# After changing Serverpod models
cd moodvoice_server && serverpod generate
```

**CI/CD Pipeline (GitHub Actions):**
1. `ci.yml`: Lint, test, build on every PR
2. `deploy-staging.yml`: Deploy to Fly.io staging on merge to `develop`
3. `deploy-production.yml`: Deploy to Fly.io production on release tag

## Architecture Validation Results

### Coherence Validation ✅

**Decision Compatibility:**
All technology choices are compatible and work together:
- Flutter + Serverpod share Dart, enabling full-stack type safety
- Riverpod 3 + GoRouter are commonly paired, well-tested together
- Drift + SQLCipher provide encrypted local storage with type-safe queries
- tflite_flutter integrates cleanly for edge ML processing
- All external services (Twilio, MessageBird, Firebase) have Dart/Flutter SDKs

**Pattern Consistency:**
Implementation patterns fully support architectural decisions:
- snake_case naming mirrors between PostgreSQL (server) and SQLCipher (local)
- Feature-first organization aligns with capability-based PRD structure
- AsyncValue pattern provides consistent async handling throughout
- Provider-level error handling integrates with Serverpod exceptions

**Structure Alignment:**
Project structure enables all architectural patterns:
- Serverpod's three-package structure (server, client, flutter) is preserved
- Feature folders contain all layers (data, domain, presentation, providers)
- core/ provides shared infrastructure without circular dependencies
- Clear boundaries prevent feature-to-feature coupling

### Requirements Coverage Validation ✅

**Functional Requirements Coverage:**

| PRD Capability Area | FR Count | Architectural Support |
|---------------------|----------|----------------------|
| Voice Analysis & Emotion Detection | 6 | check_in/, ml/ (edge), server endpoints (cloud) |
| Readiness & Pattern Intelligence | 8 | readiness/, patterns/, time-series in Drift |
| Adaptive Response System | 7 | adaptive/, tone_themes/, recommendation engine |
| Safety & Crisis Support | 10 | crisis/, trusted_circle/, escalation_service, audit_log |
| User Onboarding & Consent | 8 | onboarding/, consent/, dual storage |
| Data & Privacy Management | 8 | settings/, export/, SQLCipher encryption |
| Notifications & Engagement | 9 | notifications/, iOS/Android widgets |
| Offline & Sync | 7 | sync_service, Drift cache, queue pattern |

**All 63 functional requirements have architectural support.**

**Non-Functional Requirements Coverage:**

| NFR Category | Key Requirements | Architectural Support |
|--------------|------------------|----------------------|
| Performance | 2s edge, 3s cloud, 100ms UI | TFLite edge, async providers, local-first |
| Security | AES-256, TLS 1.3, 1hr tokens | SQLCipher, Serverpod auth, secure keychain |
| Reliability | 99.5% API, 99.9% crisis | Fly.io, dual SMS, cached crisis resources |
| Scalability | 100K→1M DAU | Auto-scaling, Redis sessions, stateless server |
| Accessibility | WCAG 2.1 AA | Custom design system, screen reader support |
| Integration | SMS, Push, Music | Twilio, MessageBird, Firebase, deep links |
| Compliance | GDPR, CCPA, BIPA | Dual consent, audit logs, export, deletion |

**All 45 non-functional requirements are architecturally addressed.**

### Implementation Readiness Validation ✅

**Decision Completeness:**
- ✅ All critical decisions documented with specific technology choices
- ✅ Version information included where relevant (Dart 3.x, Riverpod 3, etc.)
- ✅ Rationale provided for each major decision
- ✅ Trade-offs documented for key choices

**Structure Completeness:**
- ✅ Complete directory tree with all packages (server, client, flutter)
- ✅ Feature folders defined for all 8 capability areas
- ✅ File-level detail for key components
- ✅ Platform-specific directories (iOS widgets, Android widgets)

**Pattern Completeness:**
- ✅ Naming patterns with examples for DB, API, code, providers
- ✅ Structure patterns with directory templates
- ✅ Format patterns with code examples (errors, dates, JSON)
- ✅ Communication patterns (state, events, logging)
- ✅ Process patterns (error handling, loading, offline, validation)

### Gap Analysis Results

**Critical Gaps:** None identified

**Important Gaps:** None identified

**Nice-to-Have (Defer to Implementation):**
- ML model specification (emotion categories, confidence thresholds) - depends on training data
- Widget refresh interval specifics - implementation detail
- Serverpod model YAML examples - generate when creating models
- Specific test coverage targets - define in testing story

### Architecture Completeness Checklist

**✅ Requirements Analysis**
- [x] Project context thoroughly analyzed (63 FRs, 45 NFRs)
- [x] Scale and complexity assessed (HIGH - 12-15 components)
- [x] Technical constraints identified (Flutter, biometric consent, offline)
- [x] Cross-cutting concerns mapped (7 concerns identified)

**✅ Starter Template & Technology Stack**
- [x] Serverpod selected and justified
- [x] Initialization commands documented
- [x] Complementary packages identified (Riverpod, Drift, GoRouter)
- [x] Infrastructure requirements specified (Docker, PostgreSQL, Redis)

**✅ Architectural Decisions**
- [x] Data architecture defined (SQLCipher, merge sync, separate pipelines)
- [x] Security architecture defined (dual consent, separate keys, audit logs)
- [x] Communication architecture defined (Twilio + MessageBird, Firebase, deep links)
- [x] Infrastructure architecture defined (Fly.io, GitHub Actions, Sentry + Grafana)

**✅ Implementation Patterns**
- [x] Naming conventions established (20 conflict points addressed)
- [x] Structure patterns defined (feature-first, standard folders)
- [x] Format patterns specified (API responses, errors, dates)
- [x] Communication patterns documented (AsyncValue, events, logging)
- [x] Process patterns specified (error handling, loading, offline, validation)

**✅ Project Structure**
- [x] Complete directory structure defined (3 packages, all features)
- [x] Component boundaries established (layers, features, core)
- [x] Integration points mapped (internal and external)
- [x] Requirements to structure mapping complete

### Architecture Readiness Assessment

**Overall Status:** ✅ READY FOR IMPLEMENTATION

**Confidence Level:** HIGH

**Key Strengths:**
1. Full-stack Dart eliminates language context-switching and enables type-safe APIs
2. Comprehensive pattern documentation prevents AI agent implementation conflicts
3. All 63 FRs and 45 NFRs have clear architectural support
4. Security and compliance requirements (BIPA, GDPR, HIPAA-compatible) are architecturally embedded
5. Offline-first design with merge sync strategy protects user emotional data
6. Crisis safety features have redundant paths (dual SMS, cached resources)

**Areas for Future Enhancement:**
- WebSocket support for Buddy Mode (deferred to post-MVP)
- Full OAuth music integration (deep links sufficient for MVP)
- Cold storage archival (90-day PostgreSQL sufficient initially)
- Vector database for advanced pattern intelligence (Serverpod supports, defer to post-MVP)

### Implementation Handoff

**AI Agent Guidelines:**
1. Follow all architectural decisions exactly as documented
2. Use implementation patterns consistently - especially naming and structure
3. Respect project structure and component boundaries
4. Create features in `lib/features/{feature_name}/` with standard subfolders
5. Use `AsyncValue.when()` for all async state in UI
6. Log crisis events at `critical` level with required context
7. Validate consent server-side before any voice processing
8. Refer to this document for all architectural questions

**First Implementation Priority:**
```bash
# 1. Install Serverpod CLI
dart pub global activate serverpod_cli

# 2. Create project scaffold
serverpod create moodvoice

# 3. Start local infrastructure
cd moodvoice/moodvoice_server
docker compose up --build --detach

# 4. Verify setup
dart bin/main.dart --apply-migrations
```

**Implementation Sequence:**
1. Project initialization (Serverpod scaffold)
2. SQLCipher integration with Drift
3. Biometric consent flow + dual storage
4. Voice capture + edge processing
5. Cloud processing pipeline
6. Trusted Circle with separate encryption
7. SMS provider integration
8. Push notifications
9. Crisis detection + audit logging
10. Fly.io deployment + CI/CD
11. Monitoring (Sentry + Grafana)

---

## Architecture Decision Records (ADRs)

### ADR-001: Cross-Device Pivot to Tauri 2 + Svelte 5 + `dot-stash` / StencilJS + Rust (`Axum`)

- **Date:** 2026-12-14
- **Status:** Accepted (supersedes Starter Template Flutter + Serverpod; legacy codebase archived on branch `archive/flutter-serverpod`)

#### Context
MoodVoice expanded from a mobile-only target (iOS/Android) to a true **cross-device** product spanning **iOS, Android, macOS, Windows, and Linux**. The Flutter + Serverpod prototype had reached ~27% of planned stories (Epics 1–2 in review/done), with the Serverpod backend still minimal (~730 LOC, simulated ML) and on-device ML / SQLCipher encryption not yet wired.

#### Decision
Adopt a unified **pnpm + Cargo monorepo** built on:
1. **App Shell & Cross-Device Runtime:** **Tauri 2** (iOS 16.4+, Android WebView 107+, macOS 13.3+, Windows WebView2, Linux WebKitGTK 2.42+) with **Svelte 5** (Vite static SPA) handling routing, compliance guards, responsive mobile/desktop layouts, and stores.
2. **Design System:** **[`dot-stash`](https://github.com/jezoock/dot-stash) `v0.3.0`** (Light-DOM Stencil Web Components `ds-*` + configurable SCSS token engine `pkg:dot-stash/scss/engine`) paired with **`@moodvoice/theme`** (Dark-First Muted Teal `#5B9A8B`, Light Neuromorphic `#E8E4E1` / `#7D9D8C`, and scoped `[data-tone="standard"|"neutral"|"clinical"]` re-declarations via `@include ds-tokens(colorset)`) and **`@moodvoice/ui`** (domain-specific Stencil `^4.45.2` Light-DOM components `mv-*` sharing `@stencil/core` runtime via `externalRuntime: true`).
3. **Portable Native Core (`crates/mv-core` & `crates/mv-shared`):** Single Rust codebase compiled AOT for all targets:
   - AES-256 SQLCipher encrypted storage (`rusqlite` with `bundled-sqlcipher`)
   - Argon2id PIN hashing & separate-key AES-256-GCM encryption for Trusted Circle (NFR13)
   - Pure-Rust MFCC DSP (`rustfft`) and cross-platform tensor ML inference (`tract-core` / ONNX)
4. **Cloud Backend (`services/api`):** **Rust (`Axum`)** + PostgreSQL + Redis, sharing `crates/mv-shared` domain DTOs and `crates/mv-core` DSP/SER primitives with the client.

#### Consequences
- **Positive:** Identical privacy/crypto/ML behavior across desktop and mobile; zero Shadow DOM friction on accessible forms; real SQLCipher encryption from Day 1; shared Rust domain types across client and server; reusable Web Components for future Web/B2B portals.
- **Trade-offs:** Minimum iOS version moves from iOS 14 to **iOS 16.4+** (recommended 17.4+) due to `dot-stash` WebView features; mobile audio streaming, contact picking, remote push (FCM/APNs), and home screen widgets (WidgetKit/Glance) require thin native Swift/Kotlin plugins or extensions.


