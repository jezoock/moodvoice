# MoodVoice

A cross-device, voice-first emotional wellness companion built on the **"Quiet Coach"** paradigm.

> **Legacy archive:** The initial Flutter + Serverpod prototype is preserved intact on the `archive/flutter-serverpod` branch. See [ADR-001](_bmad-output/planning-artifacts/architecture.md#adr-001-cross-device-pivot-to-tauri-2--svelte-5--dot-stash--stenciljs--rust-axum) for the architectural decision behind the cross-device migration.

## Tech Stack

- **Cross-Device App Shell:** Tauri 2 (iOS 16.4+, Android, macOS, Windows, Linux) + Svelte 5 (Vite SPA)
- **Design System:** [`dot-stash`](https://github.com/jezoock/dot-stash) `v0.3.0` (Light-DOM `ds-*` Web Components + SCSS token engine) + `@moodvoice/theme` (Dark Muted Teal & Light Neuromorphic + 3 adaptive tones) + `@moodvoice/ui` (Stencil `mv-*` Light-DOM components)
- **Local Native Core (`crates/mv-core`):** Rust — SQLCipher AES-256 (`rusqlite` `bundled-sqlcipher`), Argon2id PIN hashing, separate-key AES-256-GCM Trusted Circle encryption, MFCC DSP (`rustfft`), on-device tensor inference (`tract-core`)
- **Cloud API (`services/api`):** Rust (`Axum`) sharing `crates/mv-shared` DTOs

## Monorepo Structure

```text
moodvoice/
├── packages/
│   ├── moodvoice-theme/     # SCSS theme over pkg:dot-stash/scss/engine (dark/light + 3 adaptive tones)
│   └── moodvoice-ui/        # StencilJS Light-DOM domain components (mv-*, externalRuntime: true)
├── apps/
│   └── app/                 # Svelte 5 SPA + src-tauri/ (Tauri 2 desktop & mobile shell)
├── crates/
│   ├── mv-shared/           # Shared Rust domain models, errors & Specta types
│   └── mv-core/             # SQLCipher DB, crypto, MFCC DSP, tract-core ML, Phase 0 POC
├── services/
│   └── api/                 # Axum cloud API (/health, /v1/check-ins/analyze)
└── _bmad-output/            # PRD, UX spec, Architecture + ADR-001, 55 stories
```

## Getting Started

### Prerequisites

- Node.js >= 22.12 and `pnpm`
- Rust stable toolchain (`rustc`, `cargo`)
- On Linux desktop: `libwebkit2gtk-4.1-dev`, `libgtk-3-dev`, `libayatana-appindicator3-dev`, `librsvg2-dev`, `libssl-dev`, `libasound2-dev`

### Install, Build & Test

```bash
# Install JS/CSS workspace dependencies (includes dot-stash v0.3.0)
pnpm install

# Build theme -> Stencil UI -> Svelte web bundle
pnpm build:all

# Run all JS/CSS and Rust workspace tests
pnpm test
pnpm typecheck

# Run the Svelte web preview
pnpm dev:web

# Run the Tauri 2 desktop app
pnpm dev:tauri

# Run the Axum cloud API (default http://localhost:8085)
cargo run -p moodvoice-api
```
