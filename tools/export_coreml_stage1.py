#!/usr/bin/env python3
"""Export the first two Seed-VC V1 neural components to Core ML packages.

Run on macOS with coremltools installed. This deliberately exports only
Whisper-small's encoder and CAMPPlus; the DiT/CFM and BigVGAN exports are
separate milestones because their dynamic sequence and convolution behavior
need dedicated handling.
"""

from __future__ import annotations

import argparse
import sys
from pathlib import Path

import coremltools as ct
import numpy as np
import torch
from huggingface_hub import hf_hub_download
from transformers import WhisperModel


class WhisperEncoderOnly(torch.nn.Module):
    def __init__(self, encoder: torch.nn.Module):
        super().__init__()
        self.encoder = encoder

    def forward(self, input_features: torch.Tensor) -> torch.Tensor:
        return self.encoder(input_features, return_dict=False)[0]


def convert_and_check(
    module: torch.nn.Module,
    example: tuple[torch.Tensor, ...],
    inputs: list[ct.TensorType],
    output_path: Path,
    input_name: str,
) -> None:
    module.eval()
    with torch.inference_mode():
        traced = torch.jit.trace(module, example, strict=False)
        reference = module(*example).detach().cpu().numpy()

    converted = ct.convert(
        traced,
        convert_to="mlprogram",
        inputs=inputs,
        minimum_deployment_target=ct.target.iOS17,
        compute_precision=ct.precision.FLOAT32,
    )
    converted.save(str(output_path))

    prediction = converted.predict({input_name: example[0].cpu().numpy()})
    output_key = converted.get_spec().description.output[0].name
    actual = np.asarray(prediction[output_key])
    max_abs = float(np.max(np.abs(reference - actual)))
    mean_abs = float(np.mean(np.abs(reference - actual)))
    print(
        f"{output_path.name}: shape={actual.shape}, "
        f"max_abs_error={max_abs:.8g}, mean_abs_error={mean_abs:.8g}"
    )


def export_whisper(output: Path) -> None:
    print("Loading openai/whisper-small encoder...")
    source = WhisperModel.from_pretrained(
        "openai/whisper-small",
        torch_dtype=torch.float32,
    )
    model = WhisperEncoderOnly(source.encoder).eval()
    sample = torch.zeros(1, 80, 3000, dtype=torch.float32)
    convert_and_check(
        model,
        (sample,),
        [ct.TensorType(name="input_features", shape=(1, 80, 3000))],
        output / "WhisperEncoder.mlpackage",
        "input_features",
    )


def export_campplus(seed_vc_root: Path, output: Path, checkpoint: Path | None) -> None:
    sys.path.insert(0, str(seed_vc_root))
    from modules.campplus.DTDNN import CAMPPlus

    if checkpoint is None:
        checkpoint_path = Path(
            hf_hub_download(
                repo_id="funasr/campplus",
                filename="campplus_cn_common.bin",
            )
        )
    else:
        checkpoint_path = checkpoint

    print(f"Loading CAMPPlus weights from {checkpoint_path}...")
    model = CAMPPlus(feat_dim=80, embedding_size=192)
    state = torch.load(checkpoint_path, map_location="cpu", weights_only=False)
    model.load_state_dict(state)
    model.eval()

    # A flexible frame axis allows reference clips of different lengths.
    frame_axis = ct.RangeDim(lower_bound=80, upper_bound=2500, default=300)
    sample = torch.randn(1, 300, 80, dtype=torch.float32)
    convert_and_check(
        model,
        (sample,),
        [ct.TensorType(name="fbank", shape=(1, frame_axis, 80))],
        output / "CAMPPlus.mlpackage",
        "fbank",
    )


def main() -> None:
    parser = argparse.ArgumentParser()
    parser.add_argument("--seed-vc-root", type=Path, required=True)
    parser.add_argument("--output", type=Path, default=Path("export"))
    parser.add_argument(
        "--components",
        nargs="+",
        choices=("whisper", "campplus"),
        default=("whisper", "campplus"),
    )
    parser.add_argument("--campplus-checkpoint", type=Path)
    args = parser.parse_args()

    if not args.seed_vc_root.is_dir():
        raise SystemExit(f"Seed-VC checkout not found: {args.seed_vc_root}")
    args.output.mkdir(parents=True, exist_ok=True)

    torch.set_grad_enabled(False)
    torch.manual_seed(7)

    if "whisper" in args.components:
        export_whisper(args.output)
    if "campplus" in args.components:
        export_campplus(args.seed_vc_root, args.output, args.campplus_checkpoint)


if __name__ == "__main__":
    main()
