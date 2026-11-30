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

### Component 5: downbeat + confidence/silence
- Downbeat: per-beat onset strength accumulated by bar position (beat index mod beats per bar, indices gap-filled from beat spacing), correlated with a centred accent template (tango 1, .5, .75, .5; milonga 1, .6; vals 1, .4, .4). Plan deviation (synth only): tango beat 3 now 0.75 against beat 1 at 1.0 and milonga beat 2 at 0.6 (was 0.8), otherwise downbeat 1 versus 3 is not decidable from amplitude alone. Real music will need the annotated set (DG-3) to tune the templates.
- Confidence = periodicity (autocorrelation peak / zero lag, mapped 0.15..0.5 to 0..1) x activity (mean onset energy of last 1 s relative to the window mean, mapped 0.1..0.5 to 0..1) x 0.5 if tempo is outside the pattern range +-10 percent. Whole-window silence zeroes the cached confidence.
- Measured periodicity strength: clean tango 0.80, with noise 0.60, white noise 0.04 to 0.05.
- Measured silence: confidence 1.0 before the music stops, below 0.3 after 1.18 s of silence (bar: 2.0 s) and it stays below 0.3.
- Tempo outside pattern range (tango fed 160, 170, 180 BPM): 150 -> 150 BPM conf 0.56 (inside +10 %), 160 -> reports 80 BPM (half) with conf 0.26 after the range factor (0.52 without), 170 -> 170 BPM conf 0.25 (0.50 without), 180 -> 90 BPM conf 0.0. So the half-tempo case is flagged "not sure" as Review Focus 1 requires.
- Known limitation: the DP can place a final tentative beat a little after the last real onset when the music stops (no extrapolation beyond one period); the app must use `confidence`, not beat count, to pause. Not a TODO ID yet, for the main session to decide.
- Falsified: (a) downbeat phase forced to 0: 5 of the 9 `findsDownbeatOnSynth` cases failed (all mid-bar starts except vals 200 skip 1, where the tracker's first beat happened to be a downbeat; the skip 0 cases pass by construction, they are only a sanity check). (b) activity factor removed: `reportsLowConfidenceOnSilence` failed (confidence never dropped). (c) range factor removed: my first 170 BPM test still PASSED (0.4996 against a 0.5 bar), so it was not sensitive; replaced by `neverSilentlyReportsWrongTempoOutsidePatternRange` (160/170/180), which then failed 3 times under the mutant. (d) periodicity forced to 1: `steadyNoiseHasLowConfidence` failed (confidence 1.0). Also found and fixed: vDSP_normalize with a nil output does not subtract the mean, so autocorrelation of noise gave strength 0.996; the tracker now centres the envelope for the autocorrelation.

### Component 6: TapTempo + correct(withTaps:)
- TapTempo: needs 3 taps, keeps the last 8, a gap over 2 s starts over, non-increasing taps ignored. bpm = 60 / mean interval; `phase` = last tap time modulo the period (my definition, the plan does not define it).
- `BeatTracker.correct(withTaps:)`: tapped tempo (50..200 BPM only) becomes a hint. Autocorrelation search is limited to +-8 percent of it with the pattern prior switched off, onsets on the tapped beat grid are boosted x4 before the DP so the tracker follows the user's phase, frozen beats from the first tap on are discarded. With no audio yet the estimate is built from the taps (confidence 0.5). The hint persists until the next `correct` call. Deviation to flag: the plan only says "correct(withTaps:)"; this semantics (hint, not a one-off overwrite) is my choice.
- Measured: tango at 120 BPM, locked at 120 (control without taps stays 120 within 3 %). Taps at 60 BPM on the soft beats (1.0 s, 2.0 s, ...) at t = 17 to 20 s: after 10 more seconds the estimate is within 3 % of 60 and every recent beat is within 70 ms of a whole second (the tapped phase, not the louder half-second clicks).
- Falsified: (a) tap gap reset disabled: `longGapStartsOver` failed (bpm 24). (b) hint not stored: `correctWithTapsOverridesTempo` failed (error 100 %, and phase). (c) phase boost factor 0: `correctWithTapsOverridesTempo` failed on the phase assertion only. (d) bpm formula 120/period: `tapTempoFromFourTaps`, `jitteredTapsStayWithinThreePercent`, `longGapStartsOver`, `tapsBeforeAnyAudioStillGiveAnEstimate` failed. All restored, 31 tests pass.
- Weak spot, not fixed: `tooFewTapsLeaveEstimateUnchanged` second half passes through the 50..200 BPM guard, not through the gap rule, so the gap rule is only pinned by `longGapStartsOver`.

### Component 7: realtime speed
- `processingIsRealtimeFast`: 10 s of tango audio in 4096-sample chunks (like a mic tap, includes the 0.5 s re-estimates). Measured: release 0.0026 s (first run), 0.0017 s (second run); debug 0.083 s. Bar 0.5 s, asserted only under `#if !DEBUG`; the test also asserts an estimate exists so the loop cannot be optimised away unnoticed.
- Falsified: threshold 0.5 -> 0.001 in release failed with 0.00173 s, so the assertion is live in release. Restored.
- Full suite: debug 32 tests passed, `swift test -c release` 32 tests passed (0 skipped, no env-gated tests). All accuracy bars hold in the optimised build too (the release run is the one that crosses the vDSP/unsafe-pointer boundary, so it was worth running).
- Final state: package has no dependencies beyond Foundation and Accelerate; no files, processes or network used by tests.
