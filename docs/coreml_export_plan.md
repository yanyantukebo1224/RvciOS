# Core ML export plan

## Baseline

Use the Seed-VC V1 non-F0-conditioned Whisper-small preset:

- Config: `configs/presets/config_dit_mel_seed_uvit_whisper_small_wavenet.yml`
- Checkpoint: `DiT_seed_v2_uvit_whisper_small_wavenet_bigvgan_pruned.pth`
- Audio rate: 22,050 Hz
- Feature rate: Whisper input is 16 kHz
- CAMPPlus embedding: 192
- DiT hidden size: 512

## Export order

### 0. Freeze a reference run

Before exporting, run upstream `inference.py` with one source/reference pair and save:
- decoded mono source and reference waveforms
- Whisper processor log-mel inputs and encoder outputs
- reference fbank and CAMPPlus embedding
- source and reference length-regulator outputs
- a fixed-seed CFM estimator input/output for at least one solver step
- generated mel and BigVGAN waveform

Keep the test audio private and local. Store tensor fixtures outside Git.

### 1. Whisper-small encoder

Export only the encoder, not the text decoder. Preserve the upstream Whisper feature extractor and masking behavior. Start with fixed 30-second input to avoid pretending dynamic attention masks are solved.

### 2. CAMPPlus

Export the CAMPPlus network with an input matching upstream Kaldi fbank. The Swift fbank implementation must be numerically checked against torchaudio before model parity can be assessed.

### 3. Length regulator + DiT estimator

The selected preset uses continuous content features (`is_discrete: false`), projects 768 channels to 512, and interpolates to the requested mel-frame length. Export this path separately from the CFM solver loop. The DiT estimator is evaluated repeatedly by Euler integration.

### 4. BigVGAN

Export BigVGAN after removing weight normalization as upstream inference does. Validate sample count, padding, and chunk-edge behavior.

## Validation gates

A component is not considered ported merely because Core ML conversion succeeds.

- Save the exact input tensors and PyTorch outputs.
- Run the converted model on CPU and Apple Neural Engine / GPU where supported.
- Compare shape, max absolute error, mean absolute error, and relative error.
- Listen to the complete converted output and check for clipping, buzz, discontinuities, and speaker drift.
- Record device, iPadOS version, Core ML version, model precision, and compute units.

## Quantization

Deferred. First establish floating-point behavior and audio quality. INT8 / weight compression is a later optimization, not part of the initial port.
