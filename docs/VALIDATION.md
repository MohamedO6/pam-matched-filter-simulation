# Validation

Environment: Windows, MATLAB R2025b with Communications Toolbox, Signal Processing
Toolbox, DSP System Toolbox, and Simulink. Checked on 2026-11-30.

## Standalone MATLAB simulation

- Ran the complete simulation: 100,000 symbols per experiment, eight samples per
  symbol, two pulse shapes, three PAM orders, and Eb/N0 = 0:2:20 dB.
- Exported all six figures and `results.mat` successfully.
- Checked every simulated SER against theoretical SER using a tolerance of
  `6*sqrt(p*(1-p)/N) + 3/N`, where `p` is the theoretical SER.
- Confirmed measured Gray BER does not exceed the corresponding SER.
- Inspected the generated rectangular-pulse error-rate figure.

At 10 dB, the measured 4-PAM SER was 0.0036 (rectangular) and 0.0037 (Hann),
compared with approximately 0.0035 theoretically. For 8-PAM, the corresponding
values were 0.0778 and 0.0790, compared with approximately 0.0796.

The Monte Carlo checks are statistical checks, not a claim of exact agreement
or an exhaustive verification of all parameter combinations.

## Simulink models

- Replaced sample-holding rate transitions in the rectangular model with an
  explicit 8x upsampler and a downsampler at the matched-filter peak.
- Determined its one-symbol comparison delay using an 80 dB Eb/N0 sanity run.
- Corrected the RRC receiver to make decisions on the valid PAM alphabet and
  compared these decisions with the transmitted levels.
- Set AWGN waveform powers consistently with pulse energy and samples per symbol.
- Both models recovered all compared symbols without error at 80 dB Eb/N0.
- Executed 1,000-second simulations at 0 dB Eb/N0 and checked the measured rates
  against theory with absolute tolerances of 0.04 (rectangular) and 0.06 (RRC).

| Pulse/model | Order | Simulated SER at 0 dB | Theoretical SER |
| --- | --- | --- | --- |
| Rectangular | 2 | 0.0939 | 0.0786 |
| RRC | 2 | 0.0914 | 0.0786 |
| RRC | 4 | 0.2802 | 0.2783 |
| RRC | 8 | 0.5249 | 0.5189 |

These short Simulink checks validate alignment, decisions, and noise scaling.
They are not a high-precision validation of the entire Eb/N0 sweep. The supplied
sweep scripts generate the longer curves; the full standalone MATLAB sweep was
executed as described above. Original submission models and plots remain archived
under `docs/original-models/` and `docs/original-figures/`.
