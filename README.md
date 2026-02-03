# MoodVoice

A voice-based emotional wellness companion that helps users understand their emotional patterns through daily voice check-ins.

## Project Overview

MoodVoice is a cross-platform mobile app built with Flutter and Serverpod that:
- Analyzes voice recordings to detect emotional state
- Provides a daily Emotional Readiness Score (1-10)
- Identifies patterns across check-ins
- Offers adaptive support based on emotional state
- Includes safety features with Trusted Circle integration

## Tech Stack

- **Frontend**: Flutter (iOS, Android)
- **Backend**: Serverpod (Dart)
- **Database**: PostgreSQL
- **Cache**: Redis
- **State Management**: Riverpod 3
- **Routing**: GoRouter
- **Local Storage**: Drift with SQLCipher encryption
- **Infrastructure**: Docker Compose (local), Fly.io (production)

## Prerequisites

- [Flutter SDK](https://flutter.dev/docs/get-started/install) >= 3.24.0
- [Dart SDK](https://dart.dev/get-dart) >= 3.5.0
- [Docker](https://docs.docker.com/get-docker/) and Docker Compose
- [Serverpod CLI](https://docs.serverpod.dev/): `dart pub global activate serverpod_cli`

## Project Structure

```
moodvoice/
├── moodvoice_server/      # Serverpod backend
│   ├── lib/
│   │   ├── src/
│   │   │   ├── endpoints/  # API endpoints
│   │   │   └── services/   # Business logic
│   │   └── protocol/       # Data models (YAML)
│   └── migrations/         # Database migrations
├── moodvoice_client/       # Auto-generated client library
└── moodvoice_flutter/      # Flutter mobile app
    └── lib/
        ├── core/           # Shared infrastructure
        │   ├── database/   # Drift/SQLCipher
        │   ├── services/   # Core services
        │   ├── theme/      # Design system
        │   └── widgets/    # Shared widgets
        ├── features/       # Feature modules
        ├── routing/        # GoRouter config
        └── ml/             # TFLite models
```

## Getting Started

### 1. Clone and Setup

```bash
git clone <repository-url>
cd moodvoice
```

### 2. Start Local Infrastructure

```bash
cd moodvoice_server
docker compose up --build --detach
```

This starts:
- PostgreSQL on port 8090
- Redis on port 8091
- Test databases on ports 9090, 9091

### 3. Initialize Database

```bash
cd moodvoice_server
dart bin/main.dart --apply-migrations
```

### 4. Start the Server

```bash
cd moodvoice_server
dart bin/main.dart
```

Server runs on `http://localhost:8085` (API), `8081` (Insights), `8082` (Web)

### 5. Run the Flutter App

```bash
cd moodvoice_flutter
flutter pub get
flutter run
```

## Development Workflow

### Running Tests

```bash
# Server tests
cd moodvoice_server
dart test

# Flutter tests
cd moodvoice_flutter
flutter test
```

### Code Generation

After modifying Serverpod models or Riverpod providers:

```bash
# Serverpod models
cd moodvoice_server
serverpod generate

# Flutter (Riverpod, Drift)
cd moodvoice_flutter
dart run build_runner build
```

### Linting

```bash
# Server
cd moodvoice_server
dart analyze

# Flutter
cd moodvoice_flutter
flutter analyze
```

## Architecture Decisions

- **Full-stack Dart**: Single language for frontend and backend
- **Type-safe APIs**: Auto-generated client from Serverpod endpoints
- **Offline-first**: SQLCipher encrypted local storage with sync
- **Dual voice processing**: Edge (TFLite) and Cloud options
- **Privacy by design**: GDPR/CCPA compliant, explicit consent flows

## Security

- All local data encrypted with SQLCipher (AES-256)
- Short-lived authentication tokens (1 hour max)
- Trusted Circle data encrypted with separate key
- Voice recordings never stored permanently
- Crisis audit logging with 90-day retention

## Configuration

### Environment Variables

Server configuration is in `moodvoice_server/config/`:
- `development.yaml` - Local development
- `staging.yaml` - Staging environment
- `production.yaml` - Production environment

Passwords are stored separately in `config/passwords.yaml` (not in version control).

### Flutter Environment

Set server URL when running:
```bash
flutter run --dart-define=SERVER_URL=http://localhost:8085/
```

## Contributing

1. Create a feature branch from `develop`
2. Follow the naming conventions in `architecture.md`
3. Ensure all tests pass
4. Submit a PR with description

## License

Proprietary - All rights reserved

## Support

For issues or questions, please open a GitHub issue.
