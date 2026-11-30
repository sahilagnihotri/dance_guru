# Fixed

## 2026-11-30

- P1-T7 Practice rhythms and beat tracker (`Packages/DanceGuruAudio`), commits 774b5df, baedc80, 2c8dd65, 8b52b71, ae20f16, ce4e608, 84c6e53 by the audio worker. 32 tests pass in debug and release (rerun by the main session, 0 skipped). Synth accuracy: F 0.98 to 0.99 and tempo within 0.2 percent across tango 100 to 140, milonga 80 to 120, vals 140 to 200 BPM. 10 s of audio processed in about 0.002 s in release. Worker falsified every behaviour (`agent-notes/audio.md`); main session re-falsified the F-measure. Real music accuracy still unmeasured (DG-3).
- Plan task 4: release 1 step content (14cc7a7), milonga count fix (2ad6525), sequence generator (83abf0c). 49 DanceGuruKit tests, each behaviour falsified.

- DG-1 Project 1 design approved by Sahil and the implementation plan written (`documentation/plans/2026-11-30-tango-basics-plan.md`, commit 6dcd593).
