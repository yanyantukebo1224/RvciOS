# Core ML model resources

Compiled model bundles are placed here by the GitHub Actions export workflow.

Expected names:
- WhisperEncoder.mlmodelc
- CAMPPlus.mlmodelc
- SeedVCDiT.mlmodelc
- BigVGAN.mlmodelc

Do not commit large model bundles to Git. Download the workflow artifact and import the compiled bundles into this directory in the Swift Playgrounds project when testing locally.
