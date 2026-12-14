# Multi-stage Dockerfile for MoodVoice Cloud API (Axum + PostgreSQL SQLx)
FROM rust:1.88-bookworm AS builder
WORKDIR /app

COPY Cargo.toml Cargo.lock ./
COPY crates/mv-shared crates/mv-shared
COPY crates/mv-core crates/mv-core
COPY services/api services/api
COPY apps/app/src-tauri/Cargo.toml apps/app/src-tauri/Cargo.toml

# Provide a stub src for workspace resolution while compiling only moodvoice-api
RUN mkdir -p apps/app/src-tauri/src && echo "fn main() {}" > apps/app/src-tauri/src/main.rs \
    && touch apps/app/src-tauri/src/lib.rs

RUN cargo build --release --package moodvoice-api

FROM debian:bookworm-slim AS runtime
RUN apt-get update && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /app
COPY --from=builder /app/target/release/moodvoice-api /usr/local/bin/moodvoice-api

ENV PORT=8085
ENV RUST_LOG=info
EXPOSE 8085

CMD ["/usr/local/bin/moodvoice-api"]
