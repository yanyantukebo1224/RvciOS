# RvciOS

On-device real-time voice conversion for iPadOS, designed first for iPad Air M2 and Swift Playgrounds.

## Goals
- Offline inference; no audio leaves the device.
- RVC v2-compatible 768-dimensional content features.
- Core ML model components with explicit input/output contracts.
- AVAudioEngine capture/playback and chunked streaming.
- Measure latency on-device; target 30 ms model processing and 40 ms end-to-end, not assumed.

## Current status
This repository was empty at project start. The first implementation milestone is a verified offline inference path, not a mock real-time UI.

## Planned pipeline
1. Audio preprocessing / resampling
2. Content encoder (HuBERT/ContentVec, 768-dim)
3. F0 extraction (RMVPE; parallel with content encoding)
4. Optional retrieval feature blend (disabled initially)
5. RVC v2 synthesizer (TextEncoder + Flow + NSF generator)
6. Streaming overlap-add and audio output

F0 extraction and content encoding operate in parallel on the same input audio. They join at the synthesizer.

## Development sequence
1. Lock down the exact RVC checkpoint architecture and tensor shapes.
2. Export each model component and compare Core ML outputs against the reference implementation.
3. Run a short offline clip through the complete pipeline on iPad.
4. Add chunked streaming, then profile latency and audio continuity.

## Important
No model weights are committed. Use a model you have permission to use, and keep large model artifacts out of Git history. The exporter will be implemented against the exact checkpoint architecture rather than guessing from a filename.
