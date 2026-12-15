# MoodVoice ONNX Speech Emotion Recognition (SER) Models

`mv-core::emotion::TractEmotionDetector` loads standard **ONNX (opset 13)** neural networks using pure-Rust `tract-onnx` (zero C++ / ONNX Runtime native FFI dependencies, running identically on iOS, Android, macOS, Linux, Windows, and the Axum Cloud API).

## Tensor Contract

| Tensor | Shape | Type | Description |
| :--- | :--- | :--- | :--- |
| Input `mfcc_features` | `[1, 26]` (or legacy `[1, 13]`) | `float32` | 13 temporal MFCC means + 13 temporal MFCC std-devs (`tanh(x / 25.0)` scaled). |
| Output `emotion_probs` | `[1, 10]` | `float32` | Softmax probabilities in `mv_shared::Emotion::ALL` order: `calm`, `content`, `focused`, `energized`, `mixed`, `tired`, `anxious`, `stressed`, `sad`, `overwhelmed`. |

## Swapping In Trained Weights (RAVDESS / CREMA-D / IEMOCAP)

1. **Runtime hot-swap (no rebuild required):**
   ```bash
   export MOODVOICE_ONNX_MODEL_PATH=/path/to/trained_moodvoice_ser.onnx
   ```
   Both the Tauri desktop app and `moodvoice-api` automatically detect `MOODVOICE_ONNX_MODEL_PATH` at startup and fall back to the embedded `moodvoice_ser_v1.onnx` when unset.

2. **Replacing the embedded Edge bundle:**
   Export trained MLP weights via `scripts/export_ser_onnx.py --weights weights.json --out crates/mv-core/models/moodvoice_ser_v1.onnx` (or drop any compatible PyTorch `torch.onnx.export` model matching the tensor contract above), then run `cargo test -p mv-core`.
