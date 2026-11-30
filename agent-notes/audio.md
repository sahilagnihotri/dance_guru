# audio worker, plan task 7

## Log (append only)

### Component 1: package + BeatEvaluation
- Falsified: fMeasure returned precision only. `fMeasureKnownCase` failed (0.0667 off from 2/3). Restored, passes.

### Component 2: RhythmSynth
- Beats start at 0.5 s lead-in. Tango accents 1 and 3, vals accent 1, milonga habanera onsets at 0, 0.75, 1, 1.5 beats.
- Falsified: beat spacing halved (60 -> 30 /bpm) and tango accents flattened. `synthBeatTimesMatchTempo` (33 issues), `tangoAccentsBeatsOneAndThree` and `milongaHasHabaneraOnsetBetweenBeats` failed. Restored, 9 tests pass.

### Component 3: OnsetStrength (log-compressed spectral flux, vDSP FFT, 23 ms window, 10 ms hop)
- Finding: a hard-truncated sine produces a genuine broadband click (offset flux 11 vs onset 17.5 in the correct code), so my first "offsetsAreNotOnsets" test was wrong. Changed the signal to a 100 ms fade-out.
- Falsified: (a) half-wave rectification replaced with abs: first with 0.2 threshold the test still PASSED (not sensitive); tightened to 0.02 and the mutant failed (offset 1.49 vs limit 0.35, correct code passes). (b) flux forced to 0: `onsetsPeakAtClicks` (17 issues) and `offsetsAreNotOnsets` failed. Restored, 13 tests pass.

### Component 4: BeatTracker tempo + beat phase
- Method: 10 s window, re-estimated every 0.5 s. Tempo by autocorrelation of the normalised onset envelope (score = ac(l) + 0.5 ac(2l), times a log-Gaussian prior, sigma 0.4 octave around the pattern's typical tempo, lags for 50..200 BPM). Phase by Ellis-style DP (tightness 100). Final BPM from a least-squares fit of DP beats to integer beat indices (sub-frame precision; frame rate is only 100 Hz so rounding intervals would give up to 3.3 percent error at 200 BPM). Beats older than 4 s are frozen so the estimate covers the whole song.
- Measured (debug build, 20 s synth, 44.1 kHz, all clicks perfect):
  - tango 120, 32 s: F 0.992, bpm 120.00
  - tango 100: err 0.00 %, F 0.986. tango 140: err 0.010 %, F 0.980
  - milonga 80: err 0.00 %, F 0.982. milonga 120: err 0.00 %, F 0.988
  - vals 140: err 0.010 %, F 0.980. vals 200: err 0.00 %, F 0.986
  - noisy drifting tango (120 -> 122.4 BPM over 30 s, white noise amplitude 0.05 against clicks of amplitude 1): F 0.985, bpm 122.19 (true end tempo 122.4, 0.17 %)
- Flux peak vs click time: the peak frame centre is 1.6 ms after the click, so onsetDelay stays 0.
- Falsified: (a) onsetDelay 0.1: `tracksSynthTango`, `tracksNoisyDriftingTango` (F 0.0) and `onsetPeakAlignsWithClickTime` failed. (b) bpm doubled: all 6 range cases, `tracksSynthTango` and drift test failed (err 100 %). (c) tempo prior removed (weight 1): half tempo selected, err 50 percent in tango 100, milonga 120, tango 120, drift; vals 200 err 66 percent; F as low as 0.49. All restored, 17 tests pass.
- Note: tracksTempoAcrossRange originally did not assert F; the delay mutant passed it, so I added `f >= 0.9` there.
