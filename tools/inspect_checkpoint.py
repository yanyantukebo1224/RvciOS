#!/usr/bin/env python3
"""Inspect a Seed-VC checkpoint without running inference or changing its weights."""

from __future__ import annotations

import argparse
import json
from pathlib import Path
from typing import Any

import torch
import yaml


def tensor_summary(value: Any) -> dict[str, Any]:
    if not isinstance(value, torch.Tensor):
        return {"type": type(value).__name__}
    return {
        "shape": list(value.shape),
        "dtype": str(value.dtype),
        "numel": value.numel(),
    }


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--checkpoint", required=True, type=Path)
    parser.add_argument(
        "--config",
        type=Path,
        default=Path("configs/presets/config_dit_mel_seed_uvit_whisper_small_wavenet.yml"),
    )
    parser.add_argument("--output", type=Path, default=Path("seedvc_checkpoint_report.json"))
    args = parser.parse_args()

    if not args.checkpoint.is_file():
        raise SystemExit(f"Checkpoint not found: {args.checkpoint}")
    if not args.config.is_file():
        raise SystemExit(f"Config not found: {args.config}")

    config = yaml.safe_load(args.config.read_text(encoding="utf-8"))
    # Checkpoints are executable pickle containers. Only inspect files you trust.
    checkpoint = torch.load(args.checkpoint, map_location="cpu", weights_only=False)

    report: dict[str, Any] = {
        "checkpoint": str(args.checkpoint),
        "config": str(args.config),
        "sample_rate": config["preprocess_params"]["sr"],
        "spectrogram": config["preprocess_params"]["spect_params"],
        "speech_tokenizer": config["model_params"]["speech_tokenizer"],
        "style_encoder": config["model_params"]["style_encoder"],
        "vocoder": config["model_params"]["vocoder"],
        "dit": config["model_params"]["DiT"],
        "length_regulator": config["model_params"]["length_regulator"],
        "top_level_keys": list(checkpoint.keys()) if isinstance(checkpoint, dict) else [],
        "modules": {},
    }

    state = checkpoint.get("net", {}) if isinstance(checkpoint, dict) else {}
    for module_name, module_state in state.items():
        tensors = {
            key: tensor_summary(value)
            for key, value in module_state.items()
            if isinstance(value, torch.Tensor)
        }
        report["modules"][module_name] = {
            "tensor_count": len(tensors),
            "parameter_count": sum(item["numel"] for item in tensors.values()),
            "tensors": tensors,
        }

    args.output.write_text(
        json.dumps(report, indent=2, ensure_ascii=False),
        encoding="utf-8",
    )
    print(f"Wrote {args.output}")


if __name__ == "__main__":
    main()
