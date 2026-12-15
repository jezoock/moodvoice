#!/usr/bin/env python3
"""
End-to-end Speech Emotion Recognition (SER) training-to-ONNX pipeline for MoodVoice.

Features exact bit-level parity with Rust `crates/mv-core/src/mfcc.rs` and
`crates/mv-core/src/emotion.rs` (`TractEmotionDetector`):
  - Pre-emphasis: y[n] = x[n] - 0.97 * x[n-1]
  - Framing: 25ms window, 10ms stride, Hanning window, next-power-of-2 FFT
  - Mel filterbank: 40 triangular filters between 300 Hz and min(8000 Hz, sr / 2)
  - Log-Mel -> 13 DCT-II MFCC coefficients
  - Temporal pooling: 13 means (tanh(mean / 25.0)) + 13 stds (tanh(std / 15.0)) -> float32[1, 26]
  - Classifier: MLP 26 -> hidden_dim -> ReLU -> 10 Softmax (Emotion::ALL order)
  - Export: Standard ONNX (IR v7, Opset 13) loadable directly by `tract-onnx` via
    `MOODVOICE_ONNX_MODEL_PATH` or bundled as `crates/mv-core/models/moodvoice_ser_v1.onnx`.

Usage examples:
  # 1. Fast zero-dependency verification on synthetic emotion acoustics:
  python3 scripts/train_ser_onnx.py --synthetic-smoke-test --out /tmp/moodvoice_smoke.onnx

  # 2. Train on RAVDESS, CREMA-D, or folder-per-emotion WAV dataset:
  pip install -r scripts/requirements-ml.txt
  python3 scripts/train_ser_onnx.py --data-dir ./datasets/ravdess --dataset-format ravdess \\
      --epochs 80 --hidden-dim 64 --out crates/mv-core/models/moodvoice_ser_v1.onnx
"""

from __future__ import annotations

import argparse
import cmath
import json
import math
import os
import random
import struct
import sys
import wave
from pathlib import Path
from typing import Dict, List, Optional, Sequence, Tuple

SCRIPT_DIR = Path(__file__).resolve().parent
if str(SCRIPT_DIR) not in sys.path:
    sys.path.insert(0, str(SCRIPT_DIR))

from export_ser_onnx import build_ser_onnx  # noqa: E402

try:
    import numpy as np  # type: ignore

    HAS_NUMPY = True
except ImportError:
    np = None  # type: ignore
    HAS_NUMPY = False

try:
    import torch  # type: ignore
    import torch.nn as nn  # type: ignore

    HAS_TORCH = True
except ImportError:
    torch = None  # type: ignore
    nn = None  # type: ignore
    HAS_TORCH = False

# Exact ordering of `mv_shared::Emotion::ALL`
EMOTIONS: List[str] = [
    "calm",
    "content",
    "focused",
    "energized",
    "mixed",
    "tired",
    "anxious",
    "stressed",
    "sad",
    "overwhelmed",
]
EMOTION_TO_IDX: Dict[str, int] = {name: i for i, name in enumerate(EMOTIONS)}

# Default mapping from RAVDESS emotion code (3rd hyphen-separated token) to MoodVoice classes
RAVDESS_LABEL_MAP: Dict[str, str] = {
    "01": "focused",      # neutral
    "02": "calm",         # calm
    "03": "energized",    # happy
    "04": "sad",          # sad
    "05": "stressed",     # angry
    "06": "anxious",      # fearful
    "07": "overwhelmed",  # disgust
    "08": "mixed",        # surprised
}

# Default mapping from CREMA-D 3-letter code (3rd underscore-separated token) to MoodVoice classes
CREMAD_LABEL_MAP: Dict[str, str] = {
    "NEU": "calm",
    "HAP": "energized",
    "SAD": "sad",
    "ANG": "stressed",
    "FEA": "anxious",
    "DIS": "overwhelmed",
}


# ---------------------------------------------------------------------------
# Exact Rust-parity MFCC + 26-feature extractor (`crates/mv-core/src/mfcc.rs`)
# ---------------------------------------------------------------------------

def _hz_to_mel(hz: float) -> float:
    return 2595.0 * math.log10(1.0 + hz / 700.0)


def _mel_to_hz(mel: float) -> float:
    return 700.0 * (10.0 ** (mel / 2595.0) - 1.0)


def _radix2_fft(buf: List[complex]) -> List[complex]:
    """Iterative Cooley-Tukey radix-2 FFT (zero-dependency fallback)."""
    n = len(buf)
    a = list(buf)
    j = 0
    for i in range(1, n):
        bit = n >> 1
        while j & bit:
            j ^= bit
            bit >>= 1
        j ^= bit
        if i < j:
            a[i], a[j] = a[j], a[i]

    length = 2
    while length <= n:
        half = length >> 1
        angle = -2.0 * math.pi / length
        wlen = complex(math.cos(angle), math.sin(angle))
        for start in range(0, n, length):
            w = 1.0 + 0.0j
            for k in range(half):
                u = a[start + k]
                v = a[start + k + half] * w
                a[start + k] = u + v
                a[start + k + half] = u - v
                w *= wlen
        length <<= 1
    return a


def _build_mel_filterbank(
    fft_size: int,
    sample_rate: int,
    num_mel_filters: int = 40,
    low_freq: float = 300.0,
    high_freq: float = 8000.0,
) -> List[List[float]]:
    half_size = fft_size // 2 + 1
    effective_high = min(high_freq, sample_rate / 2.0)
    mel_low = _hz_to_mel(low_freq)
    mel_high = _hz_to_mel(effective_high)

    bin_points: List[int] = []
    for i in range(num_mel_filters + 2):
        mel = mel_low + i * (mel_high - mel_low) / (num_mel_filters + 1)
        hz = _mel_to_hz(mel)
        bin_points.append(int(math.floor((fft_size + 1) * hz / sample_rate)))

    bank: List[List[float]] = []
    for m in range(1, num_mel_filters + 1):
        filt = [0.0] * half_size
        start, center, end = bin_points[m - 1], bin_points[m], bin_points[m + 1]
        if center > start:
            for k in range(start, min(center, half_size)):
                filt[k] = (k - start) / (center - start)
        if end > center:
            for k in range(center, min(end, half_size)):
                filt[k] = (end - k) / (end - center)
        bank.append(filt)
    return bank


def _build_dct_matrix(num_mfcc: int = 13, num_mel_filters: int = 40) -> List[List[float]]:
    return [
        [math.cos(math.pi * k * (n + 0.5) / num_mel_filters) for n in range(num_mel_filters)]
        for k in range(num_mfcc)
    ]


def extract_26_features(samples: Sequence[float], sample_rate: int = 16_000) -> List[float]:
    """
    Mirrors `MfccExtractor::extract_features` + `TractEmotionDetector::detect_emotion` pooling
    from Rust (`crates/mv-core/src/mfcc.rs` & `emotion.rs`).
    """
    frame_length = (sample_rate * 25) // 1000
    frame_stride = (sample_rate * 10) // 1000
    if len(samples) < frame_length:
        raise ValueError(f"Audio too short ({len(samples)} < {frame_length} samples)")

    fft_size = 1 << (frame_length - 1).bit_length()
    num_mfcc = 13
    num_mel = 40

    if HAS_NUMPY:
        x = np.asarray(samples, dtype=np.float64)
        emphasized = np.empty_like(x)
        emphasized[0] = x[0]
        emphasized[1:] = x[1:] - 0.97 * x[:-1]

        num_frames = 1 + (len(emphasized) - frame_length) // frame_stride
        idx = (
            np.arange(frame_length)[None, :]
            + (np.arange(num_frames) * frame_stride)[:, None]
        )
        frames = emphasized[idx]
        window = 0.5 * (1.0 - np.cos(2.0 * np.pi * np.arange(frame_length) / (frame_length - 1)))
        windowed = frames * window[None, :]
        spec = np.fft.rfft(windowed, n=fft_size, axis=1)
        power = (spec.real ** 2 + spec.imag ** 2) / float(fft_size)

        mel_bank = np.asarray(_build_mel_filterbank(fft_size, sample_rate, num_mel), dtype=np.float64)
        mel_energies = np.maximum(power @ mel_bank.T, 1e-10)
        log_mel = np.log(mel_energies)

        dct = np.asarray(_build_dct_matrix(num_mfcc, num_mel), dtype=np.float64)
        mfcc = log_mel @ dct.T  # [num_frames, 13]

        mean = mfcc.mean(axis=0)
        std = np.sqrt(((mfcc - mean[None, :]) ** 2).mean(axis=0))
        feats = np.concatenate([np.tanh(mean / 25.0), np.tanh(std / 15.0)])
        return [float(v) for v in feats]

    # Pure-Python stdlib fallback
    emphasized = [samples[0]] + [
        samples[i] - 0.97 * samples[i - 1] for i in range(1, len(samples))
    ]
    window = [
        0.5 * (1.0 - math.cos(2.0 * math.pi * i / (frame_length - 1)))
        for i in range(frame_length)
    ]
    mel_bank = _build_mel_filterbank(fft_size, sample_rate, num_mel)
    dct = _build_dct_matrix(num_mfcc, num_mel)
    half_size = fft_size // 2 + 1

    mfcc_frames: List[List[float]] = []
    start = 0
    while start + frame_length <= len(emphasized):
        buf = [complex(emphasized[start + i] * window[i], 0.0) for i in range(frame_length)]
        if fft_size > frame_length:
            buf.extend([0j] * (fft_size - frame_length))
        spec = _radix2_fft(buf)
        power = [
            (spec[i].real * spec[i].real + spec[i].imag * spec[i].imag) / fft_size
            for i in range(half_size)
        ]
        log_mel = [
            math.log(max(sum(p * f for p, f in zip(power, filt)), 1e-10))
            for filt in mel_bank
        ]
        coeffs = [sum(a * b for a, b in zip(row, log_mel)) for row in dct]
        mfcc_frames.append(coeffs)
        start += frame_stride

    n_frames = float(len(mfcc_frames))
    mean = [sum(frame[i] for frame in mfcc_frames) / n_frames for i in range(num_mfcc)]
    var = [
        sum((frame[i] - mean[i]) ** 2 for frame in mfcc_frames) / n_frames
        for i in range(num_mfcc)
    ]
    return [math.tanh(m / 25.0) for m in mean] + [math.tanh(math.sqrt(v) / 15.0) for v in var]


# ---------------------------------------------------------------------------
# Audio loading (16-bit PCM WAV via stdlib `wave`, optional `soundfile`)
# ---------------------------------------------------------------------------

def _resample_linear(samples: Sequence[float], src_sr: int, dst_sr: int = 16_000) -> List[float]:
    if src_sr == dst_sr or not samples:
        return list(samples)
    ratio = dst_sr / float(src_sr)
    out_len = max(1, int(round(len(samples) * ratio)))
    out: List[float] = []
    last_idx = len(samples) - 1
    for i in range(out_len):
        pos = i / ratio
        lo = int(math.floor(pos))
        hi = min(lo + 1, last_idx)
        frac = pos - lo
        out.append(samples[lo] * (1.0 - frac) + samples[hi] * frac)
    return out


def load_wav_mono_16k(path: Path) -> Tuple[List[float], int]:
    """Reads a WAV file into normalized mono float samples at 16 kHz."""
    try:
        import soundfile as sf  # type: ignore

        data, sr = sf.read(str(path), dtype="float64", always_2d=True)
        mono = data.mean(axis=1).tolist()
        return _resample_linear(mono, int(sr), 16_000), 16_000
    except ImportError:
        pass

    with wave.open(str(path), "rb") as wf:
        channels = wf.getnchannels()
        sampwidth = wf.getsampwidth()
        sr = wf.getframerate()
        raw = wf.readframes(wf.getnframes())

    if sampwidth != 2:
        raise ValueError(
            f"{path}: unsupported WAV sample width {sampwidth * 8}-bit without `soundfile` installed"
        )
    total_ints = len(raw) // 2
    ints = struct.unpack(f"<{total_ints}h", raw)
    if channels == 1:
        mono = [v / 32768.0 for v in ints]
    else:
        mono = [
            sum(ints[i + c] for c in range(channels)) / (channels * 32768.0)
            for i in range(0, total_ints, channels)
        ]
    return _resample_linear(mono, sr, 16_000), 16_000


def _infer_label(
    wav_path: Path,
    dataset_format: str,
    custom_map: Optional[Dict[str, str]] = None,
) -> Optional[str]:
    stem = wav_path.stem
    parent = wav_path.parent.name.lower()

    if dataset_format in ("folders", "auto") and parent in EMOTION_TO_IDX:
        return parent

    if dataset_format in ("ravdess", "auto"):
        parts = stem.split("-")
        if len(parts) == 7:
            mapping = custom_map or RAVDESS_LABEL_MAP
            return mapping.get(parts[2])

    if dataset_format in ("cremad", "auto"):
        parts = stem.split("_")
        if len(parts) >= 3:
            mapping = custom_map or CREMAD_LABEL_MAP
            return mapping.get(parts[2].upper())

    return None


def load_dataset(
    data_dir: Path,
    dataset_format: str,
    custom_map: Optional[Dict[str, str]] = None,
    max_files: Optional[int] = None,
) -> Tuple[List[List[float]], List[int]]:
    wav_files = sorted(data_dir.rglob("*.wav"))
    if max_files is not None:
        wav_files = wav_files[:max_files]

    xs: List[List[float]] = []
    ys: List[int] = []
    skipped = 0

    for path in wav_files:
        label = _infer_label(path, dataset_format, custom_map)
        if label is None or label not in EMOTION_TO_IDX:
            skipped += 1
            continue
        try:
            samples, sr = load_wav_mono_16k(path)
            feats = extract_26_features(samples, sr)
            xs.append(feats)
            ys.append(EMOTION_TO_IDX[label])
        except Exception as exc:
            skipped += 1
            print(f"[warn] skipping {path.name}: {exc}", file=sys.stderr)

    print(
        f"Loaded {len(xs)} labeled audio samples from {data_dir} "
        f"(skipped {skipped}, format={dataset_format})"
    )
    return xs, ys


def generate_synthetic_dataset(
    samples_per_class: int = 12,
    duration_ms: int = 600,
    seed: int = 42,
) -> Tuple[List[List[float]], List[int]]:
    """
    Synthesizes distinct prosodic acoustic profiles for each of the 10 MoodVoice emotions
    (fundamental pitch, harmonic roll-off, amplitude modulation, breathiness noise) to verify
    the end-to-end MFCC -> MLP -> ONNX -> Rust `tract-onnx` pipeline without external downloads.
    """
    rng = random.Random(seed)
    sr = 16_000
    total_samples = (sr * duration_ms) // 1000

    # (pitch_hz, harmonic_spread, am_hz, noise_level, amp)
    profiles = [
        (135.0, 1.9, 1.2, 0.015, 0.35),  # calm
        (155.0, 2.2, 2.0, 0.020, 0.40),  # content
        (175.0, 2.5, 3.0, 0.010, 0.42),  # focused
        (240.0, 3.4, 6.5, 0.025, 0.62),  # energized
        (195.0, 2.9, 4.5, 0.055, 0.38),  # mixed
        (110.0, 1.4, 0.8, 0.045, 0.20),  # tired
        (265.0, 3.9, 9.5, 0.080, 0.48),  # anxious
        (225.0, 4.2, 7.5, 0.110, 0.58),  # stressed
        (120.0, 1.6, 1.0, 0.035, 0.24),  # sad
        (295.0, 4.6, 12.0, 0.145, 0.52), # overwhelmed
    ]

    xs: List[List[float]] = []
    ys: List[int] = []

    for cls_idx, (f0, spread, am_hz, noise, amp) in enumerate(profiles):
        for _ in range(samples_per_class):
            jitter_f0 = f0 * rng.uniform(0.94, 1.06)
            jitter_amp = amp * rng.uniform(0.85, 1.15)
            jitter_noise = noise * rng.uniform(0.75, 1.25)
            phase = rng.uniform(0.0, 2.0 * math.pi)

            pcm: List[float] = []
            for i in range(total_samples):
                t = i / float(sr)
                env = 0.7 + 0.3 * math.sin(2.0 * math.pi * am_hz * t + phase)
                sig = (
                    0.55 * math.sin(2.0 * math.pi * jitter_f0 * t)
                    + 0.28 * math.sin(2.0 * math.pi * (jitter_f0 * spread) * t)
                    + 0.12 * math.sin(2.0 * math.pi * (jitter_f0 * spread * 1.9) * t)
                )
                sample = max(-1.0, min(1.0, jitter_amp * env * sig + rng.gauss(0.0, jitter_noise)))
                pcm.append(sample)

            xs.append(extract_26_features(pcm, sr))
            ys.append(cls_idx)

    return xs, ys


# ---------------------------------------------------------------------------
# Trainers: PyTorch (fast, GPU/CPU) + Pure-Python Adam MLP fallback
# ---------------------------------------------------------------------------

def _stratified_split(
    xs: List[List[float]],
    ys: List[int],
    val_ratio: float = 0.2,
    seed: int = 42,
) -> Tuple[List[List[float]], List[int], List[List[float]], List[int]]:
    rng = random.Random(seed)
    by_class: Dict[int, List[int]] = {}
    for i, y in enumerate(ys):
        by_class.setdefault(y, []).append(i)

    train_idx: List[int] = []
    val_idx: List[int] = []
    for indices in by_class.values():
        rng.shuffle(indices)
        n_val = max(1, int(round(len(indices) * val_ratio))) if len(indices) >= 2 else 0
        val_idx.extend(indices[:n_val])
        train_idx.extend(indices[n_val:])

    rng.shuffle(train_idx)
    rng.shuffle(val_idx)
    return (
        [xs[i] for i in train_idx],
        [ys[i] for i in train_idx],
        [xs[i] for i in val_idx],
        [ys[i] for i in val_idx],
    )


def _train_torch(
    x_train: List[List[float]],
    y_train: List[int],
    x_val: List[List[float]],
    y_val: List[int],
    hidden_dim: int,
    epochs: int,
    lr: float,
    seed: int,
) -> Tuple[List[float], List[float], List[float], List[float], Dict[str, float]]:
    torch.manual_seed(seed)
    device = torch.device("cuda" if torch.cuda.is_available() else "cpu")

    fc1 = nn.Linear(26, hidden_dim).to(device)
    fc2 = nn.Linear(hidden_dim, len(EMOTIONS)).to(device)
    model = nn.Sequential(fc1, nn.ReLU(), fc2).to(device)

    xt = torch.tensor(x_train, dtype=torch.float32, device=device)
    yt = torch.tensor(y_train, dtype=torch.long, device=device)
    xv = torch.tensor(x_val, dtype=torch.float32, device=device) if x_val else None
    yv = torch.tensor(y_val, dtype=torch.long, device=device) if y_val else None

    # Inverse-frequency class weights for imbalanced real SER corpora
    counts = [0] * len(EMOTIONS)
    for y in y_train:
        counts[y] += 1
    total = float(len(y_train))
    weights = [
        (total / (len(EMOTIONS) * c)) if c > 0 else 1.0
        for c in counts
    ]
    criterion = nn.CrossEntropyLoss(weight=torch.tensor(weights, dtype=torch.float32, device=device))
    optimizer = torch.optim.AdamW(model.parameters(), lr=lr, weight_decay=1e-3)

    best_val_acc = -1.0
    best_state = None

    for epoch in range(1, epochs + 1):
        model.train()
        optimizer.zero_grad()
        logits = model(xt)
        loss = criterion(logits, yt)
        loss.backward()
        optimizer.step()

        model.eval()
        with torch.no_grad():
            train_acc = (logits.argmax(dim=1) == yt).float().mean().item()
            if xv is not None and yv is not None and len(y_val) > 0:
                val_logits = model(xv)
                val_acc = (val_logits.argmax(dim=1) == yv).float().mean().item()
            else:
                val_acc = train_acc

            if val_acc >= best_val_acc:
                best_val_acc = val_acc
                best_state = {k: v.detach().cpu().clone() for k, v in model.state_dict().items()}

        if epoch == 1 or epoch == epochs or epoch % max(1, epochs // 5) == 0:
            print(
                f"[torch] epoch {epoch:3d}/{epochs}  loss={loss.item():.4f}  "
                f"train_acc={train_acc * 100:5.1f}%  val_acc={val_acc * 100:5.1f}%"
            )

    if best_state is not None:
        model.load_state_dict(best_state)

    # Note: PyTorch Linear stores weight as [out_features, in_features]; ONNX MatMul uses [in, out]
    w1_mat = fc1.weight.detach().cpu().t().contiguous().view(-1).tolist()
    b1_vec = fc1.bias.detach().cpu().contiguous().view(-1).tolist()
    w2_mat = fc2.weight.detach().cpu().t().contiguous().view(-1).tolist()
    b2_vec = fc2.bias.detach().cpu().contiguous().view(-1).tolist()

    return (
        w1_mat,
        b1_vec,
        w2_mat,
        b2_vec,
        {"best_val_accuracy": round(best_val_acc, 4), "backend": 1.0},
    )


def _train_stdlib(
    x_train: List[List[float]],
    y_train: List[int],
    x_val: List[List[float]],
    y_val: List[int],
    hidden_dim: int,
    epochs: int,
    lr: float,
    seed: int,
) -> Tuple[List[float], List[float], List[float], List[float], Dict[str, float]]:
    """Zero-dependency pure-Python 2-layer ReLU MLP trained with full-batch Adam."""
    rng = random.Random(seed)
    in_dim = 26
    num_cls = len(EMOTIONS)

    scale1 = math.sqrt(2.0 / in_dim)
    scale2 = math.sqrt(2.0 / hidden_dim)
    w1 = [rng.gauss(0.0, scale1) for _ in range(in_dim * hidden_dim)]
    b1 = [0.0] * hidden_dim
    w2 = [rng.gauss(0.0, scale2) for _ in range(hidden_dim * num_cls)]
    b2 = [0.0] * num_cls

    params = [w1, b1, w2, b2]
    m_state = [[0.0] * len(p) for p in params]
    v_state = [[0.0] * len(p) for p in params]
    beta1, beta2, eps = 0.9, 0.999, 1e-8

    def evaluate(xs_eval: List[List[float]], ys_eval: List[int]) -> float:
        if not xs_eval:
            return 0.0
        correct = 0
        for x, y in zip(xs_eval, ys_eval):
            h = [
                max(0.0, b1[j] + sum(x[i] * w1[i * hidden_dim + j] for i in range(in_dim)))
                for j in range(hidden_dim)
            ]
            logits = [
                b2[c] + sum(h[j] * w2[j * num_cls + c] for j in range(hidden_dim))
                for c in range(num_cls)
            ]
            pred = max(range(num_cls), key=lambda c: logits[c])
            if pred == y:
                correct += 1
        return correct / float(len(xs_eval))

    best_val_acc = -1.0
    best_weights = (list(w1), list(b1), list(w2), list(b2))
    n = float(len(x_train))

    for epoch in range(1, epochs + 1):
        gw1 = [0.0] * len(w1)
        gb1 = [0.0] * hidden_dim
        gw2 = [0.0] * len(w2)
        gb2 = [0.0] * num_cls
        total_loss = 0.0
        correct = 0

        for x, y in zip(x_train, y_train):
            h_pre = [
                b1[j] + sum(x[i] * w1[i * hidden_dim + j] for i in range(in_dim))
                for j in range(hidden_dim)
            ]
            h = [v if v > 0.0 else 0.0 for v in h_pre]
            logits = [
                b2[c] + sum(h[j] * w2[j * num_cls + c] for j in range(hidden_dim))
                for c in range(num_cls)
            ]
            max_l = max(logits)
            exps = [math.exp(v - max_l) for v in logits]
            sum_e = sum(exps)
            probs = [e / sum_e for e in exps]

            total_loss -= math.log(max(probs[y], 1e-12))
            if max(range(num_cls), key=lambda c: probs[c]) == y:
                correct += 1

            dlogits = [probs[c] - (1.0 if c == y else 0.0) for c in range(num_cls)]
            for c in range(num_cls):
                gb2[c] += dlogits[c]
            dh = [0.0] * hidden_dim
            for j in range(hidden_dim):
                hj = h[j]
                acc = 0.0
                base = j * num_cls
                for c in range(num_cls):
                    dl = dlogits[c]
                    gw2[base + c] += hj * dl
                    acc += w2[base + c] * dl
                dh[j] = acc if h_pre[j] > 0.0 else 0.0

            for j in range(hidden_dim):
                dhj = dh[j]
                if dhj == 0.0:
                    continue
                gb1[j] += dhj
                for i in range(in_dim):
                    gw1[i * hidden_dim + j] += x[i] * dhj

        grads = [gw1, gb1, gw2, gb2]
        bc1 = 1.0 - beta1 ** epoch
        bc2 = 1.0 - beta2 ** epoch
        for p_idx, (p, g) in enumerate(zip(params, grads)):
            ms = m_state[p_idx]
            vs = v_state[p_idx]
            for k in range(len(p)):
                gk = g[k] / n + (1e-3 * p[k] if p_idx in (0, 2) else 0.0)
                ms[k] = beta1 * ms[k] + (1.0 - beta1) * gk
                vs[k] = beta2 * vs[k] + (1.0 - beta2) * (gk * gk)
                m_hat = ms[k] / bc1
                v_hat = vs[k] / bc2
                p[k] -= lr * m_hat / (math.sqrt(v_hat) + eps)

        train_acc = correct / n
        val_acc = evaluate(x_val, y_val) if x_val else train_acc
        if val_acc >= best_val_acc:
            best_val_acc = val_acc
            best_weights = (list(w1), list(b1), list(w2), list(b2))

        if epoch == 1 or epoch == epochs or epoch % max(1, epochs // 5) == 0:
            print(
                f"[stdlib] epoch {epoch:3d}/{epochs}  loss={total_loss / n:.4f}  "
                f"train_acc={train_acc * 100:5.1f}%  val_acc={val_acc * 100:5.1f}%"
            )

    bw1, bb1, bw2, bb2 = best_weights
    return bw1, bb1, bw2, bb2, {"best_val_accuracy": round(best_val_acc, 4), "backend": 0.0}


def main() -> None:
    parser = argparse.ArgumentParser(
        description="Train a MoodVoice SER MLP classifier and export ONNX (opset 13) for tract-onnx"
    )
    parser.add_argument("--data-dir", type=Path, default=None, help="Directory with WAV audio files")
    parser.add_argument(
        "--dataset-format",
        choices=["auto", "ravdess", "cremad", "folders"],
        default="auto",
        help="Dataset naming/folder convention (default: auto)",
    )
    parser.add_argument(
        "--label-map",
        type=Path,
        default=None,
        help="Optional JSON mapping dataset codes -> MoodVoice emotion names",
    )
    parser.add_argument(
        "--synthetic-smoke-test",
        action="store_true",
        help="Train & export on synthetic acoustic emotion classes (no external dataset needed)",
    )
    parser.add_argument("--hidden-dim", type=int, default=32, help="MLP hidden layer width (default: 32)")
    parser.add_argument("--epochs", type=int, default=60, help="Training epochs (default: 60)")
    parser.add_argument("--lr", type=float, default=0.02, help="Adam learning rate (default: 0.02)")
    parser.add_argument("--seed", type=int, default=42, help="Random seed (default: 42)")
    parser.add_argument(
        "--backend",
        choices=["auto", "torch", "stdlib"],
        default="auto",
        help="Training backend (default: auto -> PyTorch if installed, else stdlib)",
    )
    parser.add_argument(
        "--out",
        type=Path,
        default=Path("crates/mv-core/models/moodvoice_ser_v1.onnx"),
        help="Output ONNX file path",
    )
    parser.add_argument(
        "--save-weights",
        type=Path,
        default=None,
        help="Optional JSON output path for exported weights + training metrics",
    )
    args = parser.parse_args()

    if not args.synthetic_smoke_test and args.data_dir is None:
        parser.error("Provide either --data-dir <path> or --synthetic-smoke-test")

    custom_map = None
    if args.label_map is not None:
        with open(args.label_map, "r", encoding="utf-8") as fh:
            custom_map = json.load(fh)

    if args.synthetic_smoke_test:
        print("Generating synthetic 10-class prosodic voice dataset (120 clips @ 16 kHz)...")
        xs, ys = generate_synthetic_dataset(samples_per_class=12, duration_ms=600, seed=args.seed)
    else:
        xs, ys = load_dataset(args.data_dir, args.dataset_format, custom_map=custom_map)

    if len(xs) < 10:
        raise SystemExit(f"Not enough training samples found ({len(xs)}). Need at least 10.")

    x_train, y_train, x_val, y_val = _stratified_split(xs, ys, val_ratio=0.2, seed=args.seed)
    print(f"Dataset split: train={len(x_train)}, val={len(x_val)}, hidden_dim={args.hidden_dim}")

    use_torch = (args.backend == "torch") or (args.backend == "auto" and HAS_TORCH)
    if args.backend == "torch" and not HAS_TORCH:
        raise SystemExit("PyTorch requested (--backend torch) but `torch` is not installed.")

    if use_torch:
        w1, b1, w2, b2, metrics = _train_torch(
            x_train, y_train, x_val, y_val, args.hidden_dim, args.epochs, args.lr, args.seed
        )
    else:
        w1, b1, w2, b2, metrics = _train_stdlib(
            x_train, y_train, x_val, y_val, args.hidden_dim, args.epochs, args.lr, args.seed
        )

    blob = build_ser_onnx(
        w1,
        b1,
        w2,
        b2,
        input_dim=26,
        hidden_dim=args.hidden_dim,
        num_classes=len(EMOTIONS),
    )
    args.out.parent.mkdir(parents=True, exist_ok=True)
    args.out.write_bytes(blob)

    if args.save_weights is not None:
        args.save_weights.parent.mkdir(parents=True, exist_ok=True)
        payload = {
            "input_dim": 26,
            "hidden_dim": args.hidden_dim,
            "emotions": EMOTIONS,
            "metrics": metrics,
            "w1": w1,
            "b1": b1,
            "w2": w2,
            "b2": b2,
        }
        args.save_weights.write_text(json.dumps(payload, indent=2), encoding="utf-8")

    print(
        f"Exported trained ONNX opset-13 SER model -> {args.out} "
        f"({len(blob)} bytes, best_val_acc={metrics['best_val_accuracy'] * 100:.1f}%)"
    )


if __name__ == "__main__":
    main()
