# RvciOS

Seed-VC-based, fully on-device voice conversion for iPadOS. The first target is iPad Air M2, with Swift Playgrounds as the preferred development environment.

## Direction

- Base model: **Seed-VC V1 DiT pipeline** (Whisper-small, non-F0-conditioned voice-conversion preset).
- Runtime: SwiftUI + Core ML + AVFoundation.
- Inference: offline on the iPad; source and reference audio stay on-device.
- Precision: start with floating-point export. INT8 / weight quantization is deliberately deferred.
- Speaker selection: a short reference recording, with reusable cached speaker conditioning where practical.
- No per-speaker RVC `.pth` model import workflow.

## Why V1 first?

The upstream V1 inference path has a clear component graph: Whisper-small speech tokenizer, CAMPPlus style encoder, length regulator, DiT/CFM estimator, and BigVGAN vocoder. We will reproduce this graph and validate each boundary before attempting the newer V2 AR + CFM pipeline.

The initial preset is `config_dit_mel_seed_uvit_whisper_small_wavenet.yml`:
- audio sample rate: 22,050 Hz
- mel: 80 bins, FFT 1024, hop 256, window 1024
- speech tokenizer: OpenAI Whisper-small
- style embedding: CAMPPlus, 192 dimensions
- content projection: 768 -> 512
- DiT: 512 hidden dimensions, 8 heads, 13 layers
- vocoder: BigVGAN v2, 22 kHz, 80-band

These values come from the upstream preset and must remain tied to the exact checkpoint/config pair used for export.

## Repository layout

- `RvciOS.swiftpm/`: Swift Playgrounds-compatible iOS app package.
- `tools/inspect_checkpoint.py`: inspect a downloaded Seed-VC checkpoint without modifying it.
- `docs/architecture.md`: model graph and tensor boundaries.
- `docs/coreml_export_plan.md`: export sequence and validation rules.

## Current implementation status

- [x] Replace the previous RVC v2 project plan with Seed-VC V1.
- [x] Create the Swift Playgrounds app shell.
- [x] Add local audio recording and reference-audio import.
- [x] Add Core ML model discovery/loading.
- [ ] Export Whisper-small encoder to Core ML.
- [ ] Export CAMPPlus to Core ML.
- [ ] Export the length regulator + DiT estimator.
- [ ] Export BigVGAN to Core ML.
- [ ] Compare each Core ML output with upstream PyTorch.
- [ ] Connect the full offline conversion pipeline.

The app intentionally does not pretend conversion works until the four model components have been exported and parity-tested.

## Model files

Model weights are not committed to this repository. The app looks for these compiled Core ML packages in its bundle:

- `WhisperEncoder.mlmodelc`
- `CAMPPlus.mlmodelc`
- `SeedVCDiT.mlmodelc`
- `BigVGAN.mlmodelc`

A model manifest and export notes live in `docs/`. Do not put multi-gigabyte checkpoints or generated model packages into Git history.

## Upstream reference

- [Plachtaa/seed-vc](https://github.com/Plachtaa/seed-vc)

This project is an independent iOS implementation, not a bundled copy of the upstream Python application. Check upstream license and each pretrained model's terms before redistribution.
