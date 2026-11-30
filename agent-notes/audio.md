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
