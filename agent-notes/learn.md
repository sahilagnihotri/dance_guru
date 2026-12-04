
## 2026-12-04 DG-113 Learn loop edges (R2-7)
- setLoop now zeroes repeats only when the new loop is a part of the step. Re-setting the full loop keeps the carried frame.
- advance counts every wrap one call spans: repeats += floor((beat - loopStart) / loopLength), at least 1.
- Tests added in LearnSessionTests: resettingTheFullLoopKeepsTheCarry, oneAdvanceSpanningSeveralLoopsCountsEveryWrap.
- Falsified: with the old LearnSession.swift both new tests FAILED (LearnSessionTests suite run, exit 65). With the fix restored the full DanceGuruTests run passed.
