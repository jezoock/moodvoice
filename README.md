# MoodVoice

A cross-device, voice-first emotional wellness companion built on the **"Quiet Coach"** paradigm (**55 / 55 BMAD stories delivered**, FR / EN bilingual).

> **Legacy archive:** The initial Flutter + Serverpod prototype is preserved intact on the `archive/flutter-serverpod` branch. See [ADR-001](_bmad-output/planning-artifacts/architecture.md#adr-001-cross-device-pivot-to-tauri-2--svelte-5--dot-stash--stenciljs--rust-axum) for the architectural decision behind the cross-device migration.

## Tech Stack

- **Cross-Device App Shell:** Tauri 2 (iOS 16.4+, Android, macOS, Windows, Linux) + Svelte 5 (Vite SPA) with full reactive **FR / EN i18n**, Desktop System Tray, native notifications (`tauri-plugin-notification`), and mobile biometrics (`tauri-plugin-biometric`)
- **Design System & Branding:** [`dot-stash`](https://github.com/jezoock/dot-stash) `v0.3.0` (Light-DOM `ds-*` Web Components + SCSS token engine) + `@moodvoice/theme` (Dark Muted Teal `#5B9A8B` & Light Neuromorphic `#E8E4E1`/`#7D9D8C` + 3 adaptive tones) + `@moodvoice/ui` (8 StencilJS `mv-*` Light-DOM components with FR/EN `locale` prop) + multi-platform Tauri/PWA icon suite
- **Local Native Core (`crates/mv-core`):** Rust — SQLCipher AES-256 (`rusqlite` `bundled-sqlcipher`), Argon2id PIN hashing + 5-attempt lockout, OS Keyring isolation, separate-key AES-256-GCM Trusted Circle encryption, zero-disk RAM-only audio capture (`cpal` + Web Audio, wiped on `Drop`), MFCC DSP (`rustfft`), pure-Rust **`tract-onnx` opset-13** SER inference (embedded + runtime hot-swap via `MOODVOICE_ONNX_MODEL_PATH`), Pattern Intelligence, Crisis Safety Net, Quiet Coach Notification Engine, and privacy-safe Widget snapshots
- **Cloud API (`services/api`):** Rust (`Axum` 0.8 + `SQLx` PostgreSQL 16) sharing `crates/mv-shared` DTOs — 1h JWT + rotating SHA-256 refresh tokens, BIPA consent gate, rate limiter, cross-device append-only sync, live **Twilio → MessageBird** SMS failover, and live **Apple APNs HTTP/2 Critical Alerts + Firebase FCM HTTP v1** push dispatch

## Monorepo Structure

```text
moodvoice/
├── packages/
│   ├── moodvoice-theme/     # SCSS theme over pkg:dot-stash/scss/engine (dark/light + 3 adaptive tones)
│   └── moodvoice-ui/        # 8 StencilJS Light-DOM components (mv-*, externalRuntime: true, FR/EN)
├── apps/
│   └── app/                 # Svelte 5 SPA (FR/EN) + src-tauri/ (Tauri 2) + Playwright E2E + native widget templates
├── crates/
│   ├── mv-shared/           # Shared Rust domain models, errors & Specta types
│   └── mv-core/             # SQLCipher DB, crypto, MFCC DSP, tract-onnx ML, patterns, crisis, notifications, sync
├── services/
│   └── api/                 # Axum Cloud API + SQLx Postgres migrations + Twilio/MessageBird + APNs/FCM + Fly.io
├── scripts/                 # Zero-dep ONNX exporter & SER training pipeline (export_ser_onnx.py, train_ser_onnx.py)
├── docs/                    # Testing & deployment guide, ML training guide, PRDs
└── _bmad-output/            # Architecture + ADR-001, UX spec, 55/55 stories done
```

## Documentation

- **[Guide de test, coûts & déploiement (FR)](docs/TESTING_AND_DEPLOYMENT.md)** — tester en mode Web Preview mocké, Tauri 2 Edge, API Axum locale/Docker PostgreSQL, vrais connecteurs Twilio/APNs/FCM, et budget 2026
- **[ONNX Model Contract](crates/mv-core/models/README.md)** & **[ML SER Training Guide](docs/ML_TRAINING.md)** — entraîner et charger ton propre modèle vocal ONNX

## Getting Started

### Prerequisites

- Node.js ≥ 22.12 and `pnpm`
- Rust stable toolchain (`rustc`, `cargo`)
- On Linux desktop: `libwebkit2gtk-4.1-dev`, `libgtk-3-dev`, `libayatana-appindicator3-dev`, `librsvg2-dev`, `libssl-dev`, `libasound2-dev`, `pkg-config`
- Docker & Docker Compose (optional, for local PostgreSQL 16 + Redis)

### Install, Build & Test

```bash
# Install JS/CSS workspace dependencies (includes dot-stash v0.3.0)
pnpm install

# Build theme -> Stencil UI -> Svelte web bundle
pnpm build:all

# Run all JS/CSS and Rust workspace unit/integration tests
pnpm test
pnpm typecheck
cargo clippy --workspace --all-targets -- -D warnings

# Run cross-device Playwright E2E suite (Desktop + Mobile Chromium)
pnpm test:e2e

# Run the Svelte web preview (100% browser-mocked, http://localhost:5173)
pnpm dev:web

# Run the Tauri 2 desktop app (real Rust SQLCipher + tract-onnx + native mic)
pnpm dev:tauri

# Run the Axum cloud API locally (in-memory on http://localhost:8085)
cargo run -p moodvoice-api

# Or run the full PostgreSQL 16 + Redis + Axum API stack via Docker Compose
docker compose up --build
```
