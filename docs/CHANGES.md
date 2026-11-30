# Repository preparation changes

- Removed generated Simulink caches, compiled artifacts, duplicate figure copies, and autosaves.
- Organized source, models, reports, and figures; kept the original submitted documents.
- Made script paths independent of the current folder and loaded Simulink models automatically.
- Fixed the random seed for the standalone MATLAB simulation.
- Measured actual Gray-labelled BER instead of presenting SER/log2(M) as a measured BER.
- Corrected normalized matched-filter waveform markers to use the same scale as the curve.
- Labelled the one-symbol MATLAB pulse as Hann to distinguish it from the Simulink RRC filter.
- Exported numerical MATLAB results for inspection and reproducibility.
- Labelled the raised-cosine model's integer error comparison as SER and used the SER reference formula.
- Corrected Simulink AWGN powers using the waveform's average power.
- Replaced the rectangular model's sample-holding rate transitions with explicit
  zero-inserting upsampling and matched-filter peak downsampling, then aligned the
  symbol comparison delay using a noiseless run.
- Corrected the RRC model's received PAM levels using nearest-level decisions
  and clipping to the valid PAM alphabet, matching the transmitted-level reference.
- Preserved the unmodified models under `docs/original-models/` for comparison.
