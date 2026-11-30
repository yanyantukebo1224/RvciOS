# RvciOS architecture

## Inference graph

```text
                         +--> Content encoder (HuBERT / ContentVec) --+
Input PCM -> framing ----|                                           |
                         +--> F0 estimator (RMVPE) -------------------+--> RVC v2 synthesizer
                                                                     |    (TextEncoder + Flow
Optional retrieval index -------------------------------------------+     + NSF generator)
                                                                          |
                                                                          v
                                                               waveform chunks
                                                                          |
                                                               overlap-add / output
```

The content encoder and F0 estimator are independent branches. Do not serialize them unnecessarily: run them concurrently where Core ML and memory scheduling permit.

## Tensor contracts to establish from the selected checkpoint

| Stage | Contract to verify |
|---|---|
| Audio input | sample rate, channel count, normalization, frame length |
| Content encoder | 768 feature channels for standard RVC v2; exact time stride and padding |
| F0 estimator | frame rate, voiced/unvoiced representation, pitch units |
| Synthesizer | feature layout, F0 shape, speaker-id input, output sample rate |
| Streaming | left/right context, chunk size, overlap, state reset rules |

The 768-dimensional statement is the standard RVC v2 feature width, not a substitute for inspecting the chosen checkpoint and its configuration.

## Export strategy

Export components separately first. This makes numerical parity failures attributable to one component and avoids tracing a huge dynamic graph before its interfaces are understood.

Potential conversion hazards to test:
- dynamic sequence lengths and tracing assumptions
- recurrent operations in RMVPE
- weight normalization and transposed convolutions in the NSF generator
- unsupported or shape-sensitive operations in the checkpoint's exact implementation

Do not silently replace an unsupported operation with a different algorithm. Record any approximation and measure its effect.

## Milestones

- M0: checkpoint/config inventory
- M1: reference inference and golden tensors
- M2: Core ML export for content encoder and F0 estimator
- M3: Core ML export for synthesizer
- M4: iPad offline parity test
- M5: streaming audio engine and latency profiling
