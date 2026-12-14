use std::net::SocketAddr;

use moodvoice_api::{ApiState, build_router};
use tracing_subscriber::EnvFilter;

#[tokio::main]
async fn main() {
    tracing_subscriber::fmt()
        .with_env_filter(EnvFilter::try_from_default_env().unwrap_or_else(|_| "info".into()))
        .init();

    let state = ApiState::from_env()
        .await
        .expect("Failed to initialize MoodVoice API state");
    let backend = state.backend_name();
    let app = build_router(state);

    let port: u16 = std::env::var("PORT")
        .ok()
        .and_then(|p| p.parse().ok())
        .unwrap_or(8085);
    let addr = SocketAddr::from(([0, 0, 0, 0], port));
    tracing::info!(
        "MoodVoice Axum API listening on http://{addr} (storage={backend})"
    );

    let listener = tokio::net::TcpListener::bind(addr)
        .await
        .expect("Failed to bind API port");
    axum::serve(listener, app)
        .await
        .expect("Axum server exited with error");
}
