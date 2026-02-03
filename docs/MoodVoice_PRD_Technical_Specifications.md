# Functional Specifications Document (PRD): MoodVoice (Technical Specifications)

**Project Name:** MoodVoice  
**Version:** 1.2  
**Status:** Detailed Technical Specifications  
**Date:** January 27, 2026  

---

## 1. Overall System Architecture

The MoodVoice application is based on a client–server architecture optimized for audio processing. The mobile client handles capture and preprocessing, while the backend orchestrates advanced analysis through specialized AI models.

| Component | Primary Role |
| :--- | :--- |
| **Mobile Client** | High-fidelity audio capture, user interface management, local storage of preferences. |
| **API Gateway** | Authentication management, request routing, and rate limiting. |
| **Analysis Engine (SER)** | Audio signal processing for emotional feature extraction. |
| **Recommendation Engine** | Business logic mapping emotions to content (Playlists, Meals, Activities). |

---

## 2. Vocal Mood Analysis (Speech Emotion Recognition – SER)

The technological core of the application relies on a hybrid approach combining off-the-shelf APIs for speed and custom models for accuracy.

### 2.1. Cloud API Options (Fast Time-to-Market)

- **Hume AI (EVI):** The most advanced solution in 2026 for empathic analysis. It goes beyond simple labels by providing scores across more than 50 emotional nuances (vocal prosody).
- **Deepgram Aura:** Excellent for real-time sentiment detection with extremely low latency, ideal for immediate feedback while the user is speaking.
- **AssemblyAI:** Uses “Sentiment Analysis” and “Audio Intelligence” models to extract semantic context in addition to acoustic emotion.

### 2.2. Machine Learning Models (Custom / Open-Source Approach)

For data sovereignty or long-term cost reduction, self-hosted models are recommended:

- **Wav2Vec 2.0 / HuBERT:** Foundation models (Self-Supervised Learning) that can be fine-tuned on emotional datasets such as RAVDESS or TESS.
- **Whisper (OpenAI):** Used for speech-to-text transcription, enabling textual sentiment analysis (NLP) to corroborate acoustic analysis.
- **MMS (Massively Multilingual Speech):** Ensures effective mood detection across multiple languages and accents.

---

## 3. Mobile Development: Stack Choices

The choice between native and cross-platform development depends on audio performance requirements and budget.

### 3.1. Cross-Platform Approach (Recommended: React Native)

- **Framework:** **React Native** with the **Expo** ecosystem.
- **Advantages:** Single codebase for iOS and Android, large community, rapid iteration.
- **Audio Libraries:** `expo-av` or `react-native-audio-recorder-player` for precise capture and format management (WAV/AAC).
- **Local Processing:** Integration of **TensorFlow Lite** for React Native to perform basic on-device mood detection.

### 3.2. Native Approach (Maximum Performance)

- **iOS:** **Swift** with **SwiftUI**. Use of **CoreML** to run SER models optimized for Apple Silicon.
- **Android:** **Kotlin** with **Jetpack Compose**. Use of the **MediaRecorder API** and **TensorFlow Lite Delegate** for mobile GPUs.
- **Justification:** Recommended only if the application must process audio intensively in the background or requires ultra-low latency.

---

## 4. Backend and Infrastructure

| Technology | Usage |
| :--- | :--- |
| **Language** | **Python 3.11+** (FastAPI) for native compatibility with data science libraries (Librosa, PyTorch). |
| **Database** | **PostgreSQL** with the **pgvector** extension to store and compare user emotional profiles. |
| **Audio Processing** | **FFmpeg** for normalization and conversion of audio formats received from mobile clients. |
| **Cache** | **Redis** to temporarily store analysis results and speed up repetitive recommendations. |
| **Hosting** | **AWS Lambda** or **Google Cloud Run** for serverless, demand-based scalability. |

---

## 5. Security and Voice Data Privacy

Since voice is biometric data, strict measures are required:

1. **Encryption:** Use of TLS 1.3 for data in transit and AES-256 for stored audio files (if retained).
2. **Anonymization:** Removal of identifying metadata from audio files before sending them to third-party APIs.
3. **Edge Processing:** Favor on-device processing for sensitive analyses so that audio never leaves the phone.

---

## 6. Technical Workflow (Pipeline)

1. **Capture:** Sampling at 16 kHz or 44.1 kHz (Mono).
2. **Preprocessing:** Ambient noise reduction via local high-pass / low-pass filtering.
3. **Inference:** Send the audio segment to the backend → Feature extraction (MFCC, Mel-spectrogram) → Model prediction.
4. **Post-processing:** Result smoothing to prevent abrupt mood changes caused by a single word.
5. **Delivery:** Send the result JSON to the mobile client to update the UI.
