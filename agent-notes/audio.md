# audio worker, plan task 7

## Log (append only)

### Component 1: package + BeatEvaluation
- Falsified: fMeasure returned precision only. `fMeasureKnownCase` failed (0.0667 off from 2/3). Restored, passes.

### Component 2: RhythmSynth
- Beats start at 0.5 s lead-in. Tango accents 1 and 3, vals accent 1, milonga habanera onsets at 0, 0.75, 1, 1.5 beats.
- Falsified: beat spacing halved (60 -> 30 /bpm) and tango accents flattened. `synthBeatTimesMatchTempo` (33 issues), `tangoAccentsBeatsOneAndThree` and `milongaHasHabaneraOnsetBetweenBeats` failed. Restored, 9 tests pass.
