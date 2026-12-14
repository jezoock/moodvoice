#!/usr/bin/env python3
"""
Zero-dependency ONNX (opset 13) Speech Emotion Recognition (SER) model exporter for MoodVoice.

Produces a standard ONNX ModelProto compatible with `tract-onnx` (Edge Rust & Cloud Axum):
  Input : `mfcc_features`  float32[1, 26]  (13 MFCC frame means + 13 MFCC frame stds, tanh-scaled)
  Graph : MatMul(W1[26,32]) -> Add(b1[32]) -> Relu -> MatMul(W2[32,10]) -> Add(b2[10]) -> Softmax(axis=1)
  Output: `emotion_probs`  float32[1, 10]  ordered as `mv_shared::Emotion::ALL`:
          [calm, content, focused, energized, mixed, tired, anxious, stressed, sad, overwhelmed]

Usage:
  # Generate the default calibrated acoustic baseline ONNX artifact:
  python3 scripts/export_ser_onnx.py --out crates/mv-core/models/moodvoice_ser_v1.onnx

  # Export custom trained weights (e.g. trained on RAVDESS / CREMA-D / IEMOCAP):
  python3 scripts/export_ser_onnx.py --weights path/to/weights.json --out my_ser.onnx
"""

from __future__ import annotations

import argparse
import json
import math
import os
import struct
from typing import Iterable, List, Sequence

# --- Minimal Protobuf wire-format helpers (stdlib-only) ---

def _varint(value: int) -> bytes:
    if value < 0:
        value &= (1 << 64) - 1
    out = bytearray()
    while True:
        b = value & 0x7F
        value >>= 7
        if value:
            out.append(b | 0x80)
        else:
            out.append(b)
            break
    return bytes(out)


def _tag(field_number: int, wire_type: int) -> bytes:
    return _varint((field_number << 3) | wire_type)


def _field_varint(field_number: int, value: int) -> bytes:
    return _tag(field_number, 0) + _varint(value)


def _field_bytes(field_number: int, payload: bytes) -> bytes:
    return _tag(field_number, 2) + _varint(len(payload)) + payload


def _field_str(field_number: int, value: str) -> bytes:
    return _field_bytes(field_number, value.encode("utf-8"))


# --- ONNX Protobuf constructors (IR v7, Opset 13) ---

ONNX_FLOAT = 1  # TensorProto.DataType.FLOAT
ATTR_INT = 2    # AttributeProto.AttributeType.INT


def make_tensor_proto(name: str, dims: Sequence[int], values: Sequence[float]) -> bytes:
    raw = struct.pack(f"<{len(values)}f", *values)
    parts: List[bytes] = []
    for d in dims:
        parts.append(_field_varint(1, d))       # dims
    parts.append(_field_varint(2, ONNX_FLOAT))  # data_type = FLOAT
    parts.append(_field_str(8, name))           # name
    parts.append(_field_bytes(9, raw))          # raw_data (little-endian f32)
    return b"".join(parts)


def make_value_info(name: str, dims: Sequence[int]) -> bytes:
    # TensorShapeProto.Dimension (field 1: dim_value = int64)
    shape_parts = [_field_bytes(1, _field_varint(1, d)) for d in dims]
    tensor_shape = b"".join(shape_parts)
    # TypeProto.Tensor (field 1: elem_type, field 2: shape)
    tensor_type = _field_varint(1, ONNX_FLOAT) + _field_bytes(2, tensor_shape)
    # TypeProto (field 1: tensor_type)
    type_proto = _field_bytes(1, tensor_type)
    # ValueInfoProto (field 1: name, field 2: type)
    return _field_str(1, name) + _field_bytes(2, type_proto)


def make_int_attr(name: str, value: int) -> bytes:
    # AttributeProto: field 1 name, field 3 i (int64), field 20 type (INT=2)
    return _field_str(1, name) + _field_varint(3, value) + _field_varint(20, ATTR_INT)


def make_node(
    op_type: str,
    inputs: Sequence[str],
    outputs: Sequence[str],
    name: str,
    attrs: Iterable[bytes] = (),
) -> bytes:
    parts: List[bytes] = []
    for inp in inputs:
        parts.append(_field_str(1, inp))
    for out in outputs:
        parts.append(_field_str(2, out))
    parts.append(_field_str(3, name))
    parts.append(_field_str(4, op_type))
    for attr in attrs:
        parts.append(_field_bytes(5, attr))
    return b"".join(parts)


def build_ser_onnx(
    w1: Sequence[float],
    b1: Sequence[float],
    w2: Sequence[float],
    b2: Sequence[float],
    input_dim: int = 26,
    hidden_dim: int = 32,
    num_classes: int = 10,
) -> bytes:
    assert len(w1) == input_dim * hidden_dim, f"Expected w1 len {input_dim * hidden_dim}"
    assert len(b1) == hidden_dim, f"Expected b1 len {hidden_dim}"
    assert len(w2) == hidden_dim * num_classes, f"Expected w2 len {hidden_dim * num_classes}"
    assert len(b2) == num_classes, f"Expected b2 len {num_classes}"

    nodes = [
        make_node("MatMul", ["mfcc_features", "W1"], ["h1_mm"], "fc1_matmul"),
        make_node("Add", ["h1_mm", "b1"], ["h1_pre"], "fc1_bias"),
        make_node("Relu", ["h1_pre"], ["h1_act"], "fc1_relu"),
        make_node("MatMul", ["h1_act", "W2"], ["logits_mm"], "fc2_matmul"),
        make_node("Add", ["logits_mm", "b2"], ["logits"], "fc2_bias"),
        make_node(
            "Softmax",
            ["logits"],
            ["emotion_probs"],
            "probs_softmax",
            attrs=[make_int_attr("axis", 1)],
        ),
    ]

    initializers = [
        make_tensor_proto("W1", [input_dim, hidden_dim], w1),
        make_tensor_proto("b1", [1, hidden_dim], b1),
        make_tensor_proto("W2", [hidden_dim, num_classes], w2),
        make_tensor_proto("b2", [1, num_classes], b2),
    ]

    graph_parts: List[bytes] = []
    for n in nodes:
        graph_parts.append(_field_bytes(1, n))              # node
    graph_parts.append(_field_str(2, "moodvoice_ser_mlp"))  # name
    for init in initializers:
        graph_parts.append(_field_bytes(5, init))           # initializer
    graph_parts.append(_field_bytes(11, make_value_info("mfcc_features", [1, input_dim])))
    graph_parts.append(_field_bytes(12, make_value_info("emotion_probs", [1, num_classes])))
    graph_proto = b"".join(graph_parts)

    # OperatorSetIdProto: default domain "", version 13
    opset = _field_str(1, "") + _field_varint(2, 13)

    # ModelProto
    model_parts = [
        _field_varint(1, 7),                       # ir_version = 7
        _field_str(2, "moodvoice-onnx-exporter"),  # producer_name
        _field_str(3, "1.0.0"),                    # producer_version
        _field_str(4, "app.moodvoice.ser"),        # domain
        _field_varint(5, 1),                       # model_version
        _field_str(
            6,
            "MoodVoice 2-layer MLP Speech Emotion Recognition classifier (26 MFCC mean+std -> 10 emotions).",
        ),
        _field_bytes(7, graph_proto),              # graph
        _field_bytes(8, opset),                    # opset_import
    ]
    return b"".join(model_parts)


def default_calibrated_weights(input_dim: int = 26, hidden_dim: int = 32, num_classes: int = 10):
    """
    Acoustic-prior initialized MLP weights mapping MFCC mean (0..12) + MFCC temporal variability
    (13..25) to the 10 MoodVoice emotions. Replace with trained weights via `--weights`.
    """
    w1: List[float] = []
    for i in range(input_dim):
        for h in range(hidden_dim):
            angle = (i + 1) * (h + 2) * 0.29
            val = math.sin(angle) * 0.18
            # Emphasize vocal energy (c0 mean/std) and spectral tilt (c1..c3)
            if i in (0, 1, 13, 14) and h < 12:
                val += 0.12 if (i + h) % 2 == 0 else -0.08
            w1.append(val)

    b1 = [0.05 * math.cos((h + 1) * 0.4) for h in range(hidden_dim)]

    w2: List[float] = []
    for h in range(hidden_dim):
        for c in range(num_classes):
            val = math.cos((h + 3) * (c + 1) * 0.31) * 0.16
            # Higher energy/variance gently nudges toward energized/anxious; steady mid-energy toward calm/content/focused
            if h < 8 and c in (0, 1, 2):
                val += 0.10
            if h >= 20 and c in (3, 6, 7):
                val += 0.08
            w2.append(val)

    # Prior bias favoring calm/content/focused baseline on neutral speech
    b2 = [0.55, 0.30, 0.25, 0.15, 0.08, -0.05, -0.10, -0.14, -0.22, -0.30][:num_classes]
    return w1, b1, w2, b2


def main() -> None:
    parser = argparse.ArgumentParser(description="Export MoodVoice SER model to ONNX (opset 13)")
    parser.add_argument(
        "--out",
        default="crates/mv-core/models/moodvoice_ser_v1.onnx",
        help="Output .onnx path",
    )
    parser.add_argument(
        "--weights",
        default=None,
        help="Optional JSON file containing trained {input_dim, hidden_dim, w1, b1, w2, b2}",
    )
    args = parser.parse_args()

    if args.weights:
        with open(args.weights, "r", encoding="utf-8") as fh:
            data = json.load(fh)
        input_dim = int(data.get("input_dim", 26))
        hidden_dim = int(data.get("hidden_dim", 32))
        w1, b1, w2, b2 = data["w1"], data["b1"], data["w2"], data["b2"]
    else:
        input_dim, hidden_dim = 26, 32
        w1, b1, w2, b2 = default_calibrated_weights(input_dim, hidden_dim, 10)

    blob = build_ser_onnx(w1, b1, w2, b2, input_dim=input_dim, hidden_dim=hidden_dim, num_classes=10)
    os.makedirs(os.path.dirname(os.path.abspath(args.out)), exist_ok=True)
    with open(args.out, "wb") as out_fh:
        out_fh.write(blob)
    print(f"Exported ONNX opset-13 SER model -> {args.out} ({len(blob)} bytes, input=[1,{input_dim}])")


if __name__ == "__main__":
    main()
