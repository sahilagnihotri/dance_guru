# audio-b notes

## 2026-12-04: DG-124, phrase level cue for the ballroom tango bar phase

Method. Measured candidate phrase cues offline (Python, numpy, on the 86 Ballroom tango excerpts and
the Krebs 2013 downbeats), tuned only on the even half (index 0, 2, 4 ...) and read the odd half last.
The cue that held up was harmonic change: for each tracked beat, the cosine distance (mean removed)
between the summed chroma of the 4 beats before it and the 4 beats after it. In Python the change at
the true downbeat beat the change at beat 3 in 78 of 85 excerpts. Averaged per bar position, it is
added to each phase score as weight times the raw mean change (a cosine distance, median about 0.1).

Shipped in the streaming BeatTracker: new `Chroma` (4096 point Hann FFT every 2 onset hops, log
magnitudes 60 Hz to 2 kHz folded to 12 pitch classes), a 20 s chroma ring, per beat harmonic change,
and a harmonic term in `barPhase`. Weight 8 for `.ballroomTango` only; 0 elsewhere, and chroma is not
computed at all when the weight is 0.

A first version divided the per position means by their mean (unit mean, weight 1). It scored 72 of
86 but broke `BallroomTangoDownbeatTests` variant 2 (habanera, one A minor chord throughout, 128 BPM,
skips 0, 2, 3: downbeat F 0.0). With a constant chord the changes are all noise, and dividing by the
mean blew that noise up to full size. Keeping the raw cosine distance makes such music vote near flat.
Python sweep of the raw weight on the halves (even, odd): 0.5 (31, 38), 1 (32, 39), 2 (31, 38),
3 (32, 38), 4 (33, 38), 6 (33, 39), 8 (34, 40), 12 (33, 40), 16 (33, 39). 8 was best on the even half.

Results, swift test debug and release identical:

| | beat F | downbeat F | bar phase | offsets 0,1,2,3,none |
|---|---|---|---|---|
| before, all 86 | 0.892 | 0.673 | 64 | 64,2,12,7,1 |
| before, even 43 | 0.880 | 0.610 | 28 | 28,2,8,4,1 |
| before, odd 43 | 0.903 | 0.735 | 36 | 36,0,4,3,0 |
| after, all 86 | 0.892 | 0.756 | 73 | 73,1,7,4,1 |
| after, even 43 (tuned) | 0.880 | 0.668 | 32 | 32,1,6,3,1 |
| after, odd 43 (held out) | 0.903 | 0.843 | 41 | 41,0,1,1,0 |

Beat F does not move: the vote only picks the phase. 13 excerpts are still wrong, most of them on
beat 3 (7) and on the even half (11 of 13).

Pins (BallroomDatasetEvaluation): beat F 0.87, downbeat F 0.74, bar phase 72, even 31, odd 40. The
weak pin is fixed: new rows run the same tracker with the harmonic vote off and pin 62 all, 27 even,
34 odd, because with the harmonic vote on, reverting the low band vote leaves the even half at 32.

Falsified, each mutant restored afterwards:
- harmonic weight 0: `chordChangesOverruleALouderBeatThree` fails (beat 1 hits 0, beat 3 hits 10),
  dataset pins fail on downbeat F 0.673, all 64, even 28, odd 36.
- low band weight 0: 6 issues; shipped all 68, downbeat F, odd 36; noHarmony rows all 58, even 26
  (below 27, the case the old pin missed), odd 32.
- pitch class off by one: `chromaOfAnAPeaksOnItsPitchClass` fails.
- unit mean scaling (the first version): `findsBallroomDownbeatOnSourcedArrangement` variant 2 fails,
  so that existing test guards the abstain behaviour.

Not done: the harmonic vote is off for Argentine tango, milonga and vals because there is no
annotated real audio for them to measure on. Swift test runs bare now (the sandbox note in audio.md
applied to piped runs); the dataset evaluation takes about 3 minutes in debug, 1 s in release.
