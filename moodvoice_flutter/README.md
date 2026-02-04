# MoodVoice Flutter App

A voice-based emotional wellness companion mobile app built with Flutter.

## Table of Contents

- [Prerequisites](#prerequisites)
- [System Requirements](#system-requirements)
- [Step-by-Step Installation](#step-by-step-installation)
- [Running the App](#running-the-app)
- [Running Tests](#running-tests)
- [Code Generation](#code-generation)
- [Project Structure](#project-structure)
- [Troubleshooting](#troubleshooting)

---

## Prerequisites

Before you begin, ensure you have the following installed on your system:

| Tool | Minimum Version | Purpose |
|------|-----------------|---------|
| Flutter SDK | 3.24.0 | Cross-platform framework |
| Dart SDK | 3.5.0 | Programming language (included with Flutter) |
| Git | 2.0+ | Version control |
| Xcode | 15.0+ | iOS development (macOS only) |
| Android Studio | 2023.1+ | Android development & emulators |
| VS Code or IntelliJ | Latest | IDE with Flutter plugin |

---

## System Requirements

### macOS
- macOS 12 (Monterey) or later
- 8GB RAM minimum (16GB recommended)
- 20GB free disk space

### Windows
- Windows 10 (64-bit) or later
- 8GB RAM minimum (16GB recommended)
- 20GB free disk space
- Enable Developer Mode in Settings

### Linux
- Ubuntu 20.04 LTS or equivalent
- 8GB RAM minimum
- 20GB free disk space

---

## Step-by-Step Installation

### Step 1: Install Flutter SDK

#### macOS (using Homebrew)
```bash
# Install Homebrew if not installed
/bin/bash -c "$(curl -fsSL https://raw.githubusercontent.com/Homebrew/install/HEAD/install.sh)"

# Install Flutter
brew install --cask flutter

# Verify installation
flutter --version
```

#### macOS/Linux (Manual)
```bash
# Download Flutter SDK
cd ~
git clone https://github.com/flutter/flutter.git -b stable

# Add Flutter to PATH (add to ~/.bashrc or ~/.zshrc)
export PATH="$PATH:$HOME/flutter/bin"

# Apply changes
source ~/.bashrc  # or source ~/.zshrc

# Verify installation
flutter --version
```

#### Windows
1. Download Flutter SDK from https://docs.flutter.dev/get-started/install/windows
2. Extract to `C:\src\flutter` (avoid `Program Files` due to permissions)
3. Add `C:\src\flutter\bin` to your PATH environment variable
4. Open new terminal and verify:
```powershell
flutter --version
```

### Step 2: Run Flutter Doctor

This command checks your environment and shows what's missing:

```bash
flutter doctor -v
```

**Expected output** (all checkmarks):
```
[✓] Flutter (Channel stable, 3.24.x)
[✓] Android toolchain
[✓] Xcode (macOS only)
[✓] Chrome
[✓] Android Studio
[✓] VS Code
[✓] Connected device
```

Fix any issues shown with `[✗]` or `[!]` before proceeding.

### Step 3: Install Android Studio & SDK

1. Download Android Studio from https://developer.android.com/studio
2. Run the installer and complete setup wizard
3. Open Android Studio > Settings/Preferences > Languages & Frameworks > Android SDK
4. Install the following SDK components:
   - **SDK Platforms tab**: Android 14 (API 34)
   - **SDK Tools tab**:
     - Android SDK Build-Tools 34
     - Android SDK Command-line Tools
     - Android Emulator
     - Android SDK Platform-Tools

5. Accept licenses:
```bash
flutter doctor --android-licenses
# Press 'y' to accept all licenses
```

### Step 4: Create Android Emulator

```bash
# List available system images
flutter emulators

# Create a new emulator
flutter emulators --create --name pixel_7_api_34

# Or use Android Studio:
# Tools > Device Manager > Create Device > Pixel 7 > API 34
```

### Step 5: Install Xcode (macOS only)

1. Install Xcode from the Mac App Store
2. Open Xcode and accept the license agreement
3. Install command-line tools:
```bash
sudo xcode-select --install
```
4. Configure Xcode:
```bash
sudo xcode-select -s /Applications/Xcode.app/Contents/Developer
```
5. Accept Xcode license:
```bash
sudo xcodebuild -license accept
```
6. Install CocoaPods (iOS dependency manager):
```bash
sudo gem install cocoapods
# Or with Homebrew:
brew install cocoapods
```

### Step 6: Install IDE Plugins

#### VS Code
1. Open VS Code
2. Go to Extensions (Cmd/Ctrl + Shift + X)
3. Search and install:
   - **Flutter** (by Dart Code)
   - **Dart** (by Dart Code)
   - **Flutter Riverpod Snippets** (optional, for Riverpod development)

#### Android Studio / IntelliJ
1. Open Settings/Preferences > Plugins
2. Search and install:
   - **Flutter**
   - **Dart**

### Step 7: Clone the Repository

```bash
# Clone the repository
git clone <repository-url> moodvoice
cd moodvoice
```

### Step 8: Install Flutter Dependencies

```bash
# Navigate to Flutter app directory
cd moodvoice_flutter

# Get all dependencies
flutter pub get
```

**What this does:**
- Downloads all packages listed in `pubspec.yaml`
- Creates `pubspec.lock` with exact versions
- Sets up the `.dart_tool` directory

### Step 9: Generate Code

The project uses code generation for:
- **Drift**: Database models and queries
- **Riverpod**: Provider code generation

```bash
# Run build_runner to generate code
dart run build_runner build --delete-conflicting-outputs
```

**Expected output:**
```
[INFO] Generating build script...
[INFO] Running build...
[INFO] Succeeded after X.Xs with X outputs
```

### Step 10: iOS Setup (macOS only)

```bash
# Navigate to iOS directory
cd ios

# Install CocoaPods dependencies
pod install

# Return to Flutter directory
cd ..
```

**Note:** If `pod install` fails, try:
```bash
pod repo update
pod install --repo-update
```

---

## Running the App

### Start an Emulator/Simulator

```bash
# List available devices
flutter devices

# Start Android emulator
flutter emulators --launch pixel_7_api_34

# Or start iOS simulator (macOS)
open -a Simulator
```

### Run the App

```bash
# Run in debug mode (default)
flutter run

# Run on specific device (if multiple connected)
flutter run -d <device-id>

# Run in release mode
flutter run --release

# Run with specific server URL
flutter run --dart-define=SERVER_URL=http://localhost:8085/
```

### Hot Reload & Hot Restart

While the app is running:
- Press `r` for **Hot Reload** (applies changes without losing state)
- Press `R` for **Hot Restart** (restarts app, loses state)
- Press `q` to quit

---

## Running Tests

### Run All Tests

```bash
# Run all tests
flutter test

# Run with verbose output
flutter test --reporter expanded

# Run with coverage
flutter test --coverage
```

**Expected output:**
```
00:18 +356: All tests passed!
```

### Run Specific Test Files

```bash
# Run a single test file
flutter test test/features/consent/domain/models/consent_record_test.dart

# Run all tests in a directory
flutter test test/features/consent/

# Run tests matching a pattern
flutter test --name="ConsentNotifier"
```

### Run Tests with Coverage Report

```bash
# Generate coverage
flutter test --coverage

# View coverage report (requires lcov)
# macOS: brew install lcov
# Ubuntu: sudo apt-get install lcov
genhtml coverage/lcov.info -o coverage/html

# Open the report
open coverage/html/index.html  # macOS
xdg-open coverage/html/index.html  # Linux
```

### Test Categories

| Directory | Description | Count |
|-----------|-------------|-------|
| `test/features/auth/` | Authentication tests | ~100 |
| `test/features/onboarding/` | Onboarding flow tests | ~70 |
| `test/features/consent/` | Consent flow tests | ~179 |
| `test/core/` | Core utilities tests | ~7 |

---

## Code Generation

### When to Run Code Generation

Run code generation after modifying:
- Drift database tables (`lib/core/database/tables/`)
- Drift DAOs (`lib/core/database/daos/`)
- Riverpod providers with `@riverpod` annotation

### Commands

```bash
# One-time build
dart run build_runner build --delete-conflicting-outputs

# Watch mode (auto-rebuild on changes)
dart run build_runner watch --delete-conflicting-outputs

# Clean generated files
dart run build_runner clean
```

### Generated Files

Generated files have these extensions:
- `.g.dart` - Drift database code
- `.freezed.dart` - Freezed immutable classes (if used)

**Do not edit generated files manually.** They will be overwritten.

---

## Project Structure

```
moodvoice_flutter/
├── lib/
│   ├── main.dart                 # App entry point
│   ├── app.dart                  # Root widget with providers
│   ├── core/                     # Shared infrastructure
│   │   ├── database/             # Drift/SQLCipher setup
│   │   │   ├── app_database.dart # Database definition
│   │   │   ├── tables/           # Table definitions
│   │   │   └── daos/             # Data access objects
│   │   ├── services/             # Core services
│   │   ├── theme/                # Design system
│   │   │   ├── app_colors.dart   # Color palette
│   │   │   ├── app_typography.dart
│   │   │   └── app_theme.dart
│   │   └── widgets/              # Shared widgets
│   ├── features/                 # Feature modules
│   │   ├── auth/                 # Authentication (Story 1.2)
│   │   │   ├── data/             # Repositories, services
│   │   │   ├── domain/           # Models, use cases
│   │   │   ├── presentation/     # Screens, widgets
│   │   │   └── providers/        # Riverpod providers
│   │   ├── onboarding/           # Onboarding (Story 1.3)
│   │   ├── consent/              # Consent flow (Story 1.4)
│   │   └── home/                 # Home screen
│   └── routing/                  # GoRouter configuration
│       └── app_router.dart
├── test/                         # Test files (mirrors lib/)
│   ├── features/
│   │   ├── auth/
│   │   ├── onboarding/
│   │   └── consent/
│   └── core/
├── android/                      # Android-specific code
├── ios/                          # iOS-specific code
├── pubspec.yaml                  # Dependencies
└── README.md                     # This file
```

---

## Key Dependencies

| Package | Version | Purpose |
|---------|---------|---------|
| `flutter_riverpod` | ^2.5.0 | State management |
| `go_router` | ^14.0.0 | Navigation/routing |
| `drift` | ^2.18.0 | SQLite ORM |
| `sqlcipher_flutter_libs` | ^0.6.0 | Encrypted SQLite |
| `flutter_secure_storage` | ^9.0.0 | Secure key-value storage |
| `local_auth` | ^2.2.0 | Biometric authentication |
| `shared_preferences` | ^2.2.0 | Simple key-value storage |
| `serverpod_flutter` | 2.9.2 | Server connection |

---

## Troubleshooting

### Common Issues

#### 1. `flutter pub get` fails
```bash
# Clear pub cache and retry
flutter pub cache clean
flutter pub get
```

#### 2. Code generation fails
```bash
# Clean and rebuild
dart run build_runner clean
dart run build_runner build --delete-conflicting-outputs
```

#### 3. iOS build fails with CocoaPods error
```bash
cd ios
rm -rf Pods Podfile.lock
pod install --repo-update
cd ..
flutter clean
flutter pub get
```

#### 4. Android build fails
```bash
# Clean Gradle cache
cd android
./gradlew clean
cd ..
flutter clean
flutter pub get
```

#### 5. "No connected devices"
```bash
# Check connected devices
flutter devices

# For Android, ensure USB debugging is enabled
# For iOS simulator:
open -a Simulator

# For Android emulator:
flutter emulators --launch <emulator-name>
```

#### 6. Drift/SQLite errors on Linux
```bash
# Install SQLite development libraries
sudo apt-get install libsqlite3-dev
```

#### 7. Tests fail with "SharedPreferences not initialized"
This is expected in some tests. The test setup mocks SharedPreferences:
```dart
setUp(() {
  SharedPreferences.setMockInitialValues({});
});
```

### Getting Help

1. Run `flutter doctor -v` and check all items are green
2. Check the [Flutter documentation](https://docs.flutter.dev)
3. Search [Stack Overflow](https://stackoverflow.com/questions/tagged/flutter)
4. Open an issue in the repository

---

## Development Notes

### Running Without Server

The app can run without the backend server for frontend development:
- Authentication uses local storage
- Onboarding flows work offline
- Consent is stored locally via SharedPreferences

### Environment Variables

```bash
# Development (default)
flutter run

# With custom server URL
flutter run --dart-define=SERVER_URL=http://192.168.1.100:8085/
```

### Debugging

```bash
# Run with DevTools
flutter run --debug

# Then press 'd' to open DevTools in browser
```

### Linting

```bash
# Run linter
flutter analyze

# Fix auto-fixable issues
dart fix --apply
```

---

## Current Test Status

```
Total Tests: 356
├── Auth Feature: ~100 tests
├── Onboarding Feature: ~70 tests
├── Consent Feature: 179 tests
└── Core: ~7 tests

All tests passing ✓
```

---

## License

Proprietary - All rights reserved
