use std::sync::{Arc, Mutex};
use std::time::Instant;

use mv_core::{AudioBuffer, SilenceDetector, rms_amplitude};
use mv_shared::{AppError, RecordingStatus};

#[cfg(not(any(target_os = "android", target_os = "ios")))]
use std::sync::mpsc;

/// Shared telemetry updated live from the audio callback thread.
struct LiveCaptureBuffer {
    samples: Vec<f64>,
    sample_rate: usize,
    started_at: Instant,
    latest_amplitude: f64,
    silence: SilenceDetector,
    source: String,
}

impl LiveCaptureBuffer {
    fn new(sample_rate: usize, source: impl Into<String>) -> Self {
        Self {
            samples: Vec::with_capacity(sample_rate * 10),
            sample_rate,
            started_at: Instant::now(),
            latest_amplitude: 0.0,
            silence: SilenceDetector::default(),
            source: source.into(),
        }
    }

    fn push_mono_chunk(&mut self, chunk: &[f64]) {
        // Hard safety cap: 90 seconds of audio in RAM max (Story 2.1 target < 60s).
        let max_samples = self.sample_rate.saturating_mul(90);
        let available = max_samples.saturating_sub(self.samples.len());
        if available > 0 {
            let take = chunk.len().min(available);
            self.samples.extend_from_slice(&chunk[..take]);
        }
        let amp = rms_amplitude(chunk);
        self.latest_amplitude = amp;
        self.silence.push_amplitude(amp);
    }

    fn wipe(&mut self) {
        self.samples.fill(0.0);
        self.samples.clear();
        self.latest_amplitude = 0.0;
        self.silence.reset();
    }
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
enum WorkerCmd {
    Stop(mpsc::Sender<()>),
}

struct ActiveRecording {
    buffer: Arc<Mutex<LiveCaptureBuffer>>,
    #[cfg(not(any(target_os = "android", target_os = "ios")))]
    stop_tx: mpsc::Sender<WorkerCmd>,
}

/// Thread-safe native microphone recorder (`cpal` on macOS/Windows/Linux).
/// Never writes voice files to disk — captures directly into a RAM buffer wiped on cancel/drop.
#[derive(Default)]
pub struct NativeAudioRecorder {
    active: Mutex<Option<ActiveRecording>>,
}

impl NativeAudioRecorder {
    pub fn start(&self) -> Result<RecordingStatus, AppError> {
        let mut guard = self
            .active
            .lock()
            .map_err(|_| AppError::Audio("Audio recorder lock poisoned".to_string()))?;

        if guard.is_some() {
            return Err(AppError::Audio("Recording is already in progress".to_string()));
        }

        #[cfg(not(any(target_os = "android", target_os = "ios")))]
        {
            use cpal::traits::{DeviceTrait, HostTrait, StreamTrait};

            let host = cpal::default_host();
            let device = host.default_input_device().ok_or_else(|| {
                AppError::Audio("no_native_microphone: No default audio input device found".to_string())
            })?;
            let config = device.default_input_config().map_err(|e| {
                AppError::Audio(format!("no_native_microphone: Failed to query mic config: {e}"))
            })?;

            let sample_rate = config.sample_rate().0 as usize;
            let channels = config.channels() as usize;
            let sample_format = config.sample_format();
            let stream_config: cpal::StreamConfig = config.into();

            let shared = Arc::new(Mutex::new(LiveCaptureBuffer::new(sample_rate, "cpal-native")));
            let worker_buf = Arc::clone(&shared);
            let (stop_tx, stop_rx) = mpsc::channel::<WorkerCmd>();
            let (ready_tx, ready_rx) = mpsc::channel::<Result<(), String>>();

            std::thread::spawn(move || {
                let err_fn = |err| {
                    tracing::warn!(error = %err, "cpal input stream error");
                };

                let stream_res = match sample_format {
                    cpal::SampleFormat::F32 => device.build_input_stream(
                        &stream_config,
                        move |data: &[f32], _| {
                            let mono = downmix_f32(data, channels);
                            if let Ok(mut buf) = worker_buf.lock() {
                                buf.push_mono_chunk(&mono);
                            }
                        },
                        err_fn,
                        None,
                    ),
                    cpal::SampleFormat::I16 => device.build_input_stream(
                        &stream_config,
                        move |data: &[i16], _| {
                            let mono = downmix_i16(data, channels);
                            if let Ok(mut buf) = worker_buf.lock() {
                                buf.push_mono_chunk(&mono);
                            }
                        },
                        err_fn,
                        None,
                    ),
                    cpal::SampleFormat::U16 => device.build_input_stream(
                        &stream_config,
                        move |data: &[u16], _| {
                            let mono = downmix_u16(data, channels);
                            if let Ok(mut buf) = worker_buf.lock() {
                                buf.push_mono_chunk(&mono);
                            }
                        },
                        err_fn,
                        None,
                    ),
                    other => {
                        let _ = ready_tx.send(Err(format!("Unsupported sample format: {other:?}")));
                        return;
                    }
                };

                let stream = match stream_res {
                    Ok(s) => s,
                    Err(e) => {
                        let _ = ready_tx.send(Err(format!("Failed to build input stream: {e}")));
                        return;
                    }
                };

                if let Err(e) = stream.play() {
                    let _ = ready_tx.send(Err(format!("Failed to start mic stream: {e}")));
                    return;
                }

                let _ = ready_tx.send(Ok(()));

                // Keep stream alive until stopped.
                if let Ok(WorkerCmd::Stop(ack)) = stop_rx.recv() {
                    drop(stream);
                    let _ = ack.send(());
                }
            });

            match ready_rx.recv() {
                Ok(Ok(())) => {
                    *guard = Some(ActiveRecording {
                        buffer: shared,
                        stop_tx,
                    });
                    Ok(RecordingStatus {
                        is_recording: true,
                        duration_ms: 0,
                        amplitude: 0.0,
                        silence_detected: false,
                        source: "cpal-native".to_string(),
                    })
                }
                Ok(Err(msg)) => Err(AppError::Audio(format!("no_native_microphone: {msg}"))),
                Err(_) => Err(AppError::Audio(
                    "no_native_microphone: Audio worker terminated unexpectedly".to_string(),
                )),
            }
        }

        #[cfg(any(target_os = "android", target_os = "ios"))]
        {
            Err(AppError::Audio(
                "no_native_microphone: Mobile recording delegates to WebView/plugin bridge"
                    .to_string(),
            ))
        }
    }

    pub fn status(&self) -> Result<RecordingStatus, AppError> {
        let guard = self
            .active
            .lock()
            .map_err(|_| AppError::Audio("Audio recorder lock poisoned".to_string()))?;

        let Some(ref active) = *guard else {
            return Ok(RecordingStatus {
                is_recording: false,
                duration_ms: 0,
                amplitude: 0.0,
                silence_detected: false,
                source: "idle".to_string(),
            });
        };

        let buf = active
            .buffer
            .lock()
            .map_err(|_| AppError::Audio("Audio buffer lock poisoned".to_string()))?;

        Ok(RecordingStatus {
            is_recording: true,
            duration_ms: buf.started_at.elapsed().as_millis() as u32,
            amplitude: buf.latest_amplitude,
            silence_detected: buf.silence.is_silent(),
            source: buf.source.clone(),
        })
    }

    pub fn stop(&self) -> Result<AudioBuffer, AppError> {
        let active = self
            .active
            .lock()
            .map_err(|_| AppError::Audio("Audio recorder lock poisoned".to_string()))?
            .take()
            .ok_or_else(|| AppError::Audio("No recording is currently active".to_string()))?;

        #[cfg(not(any(target_os = "android", target_os = "ios")))]
        {
            let (ack_tx, ack_rx) = mpsc::channel();
            let _ = active.stop_tx.send(WorkerCmd::Stop(ack_tx));
            let _ = ack_rx.recv();
        }

        let mut buf = active
            .buffer
            .lock()
            .map_err(|_| AppError::Audio("Audio buffer lock poisoned".to_string()))?;
        let duration_ms = buf.started_at.elapsed().as_millis() as u32;
        let sample_rate = buf.sample_rate;
        let samples = std::mem::take(&mut buf.samples);
        buf.wipe();

        AudioBuffer::new(samples, sample_rate, duration_ms)
    }

    pub fn cancel(&self) -> Result<(), AppError> {
        let active = self
            .active
            .lock()
            .map_err(|_| AppError::Audio("Audio recorder lock poisoned".to_string()))?
            .take();

        if let Some(active) = active {
            #[cfg(not(any(target_os = "android", target_os = "ios")))]
            {
                let (ack_tx, ack_rx) = mpsc::channel();
                let _ = active.stop_tx.send(WorkerCmd::Stop(ack_tx));
                let _ = ack_rx.recv();
            }
            if let Ok(mut buf) = active.buffer.lock() {
                buf.wipe();
            }
        }
        Ok(())
    }
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
fn downmix_f32(data: &[f32], channels: usize) -> Vec<f64> {
    let ch = channels.max(1);
    data.chunks(ch)
        .map(|frame| {
            let sum: f64 = frame.iter().map(|&s| f64::from(s)).sum();
            (sum / ch as f64).clamp(-1.0, 1.0)
        })
        .collect()
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
fn downmix_i16(data: &[i16], channels: usize) -> Vec<f64> {
    let ch = channels.max(1);
    data.chunks(ch)
        .map(|frame| {
            let sum: f64 = frame
                .iter()
                .map(|&s| f64::from(s) / f64::from(i16::MAX))
                .sum();
            (sum / ch as f64).clamp(-1.0, 1.0)
        })
        .collect()
}

#[cfg(not(any(target_os = "android", target_os = "ios")))]
fn downmix_u16(data: &[u16], channels: usize) -> Vec<f64> {
    let ch = channels.max(1);
    data.chunks(ch)
        .map(|frame| {
            let sum: f64 = frame
                .iter()
                .map(|&s| (f64::from(s) - 32768.0) / 32768.0)
                .sum();
            (sum / ch as f64).clamp(-1.0, 1.0)
        })
        .collect()
}
