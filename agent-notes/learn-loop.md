
## 2026-12-04 learn-loop (DG-101)

Cause: LearnView built `PracticeSequence.single(step)` and LearnSession wrapped the clock back to beat 0,
so a figure ending turned (ORT 270, back corte 135) restarted from its start rotation.

Choice: carry. Repeat n is the figure chained n times with PlacedStep.placing (Playback/LoopCarry.swift).
Why not recentre with a crossfade: measured drift of the start centre over 12 repeats stays bounded
because the rotated per repeat travel closes after a full cycle. ORT max 0.84 m (cycle 4), back corte max
0.31 m (cycle 8). No recentre or crossfade needed. Figures with net turn 0 or a whole number of turns are
not carried (keep the old behaviour). Partial loops (counts a...b not the whole step) do not carry.
FootprintMapView still uses the figure's own frame (.single) because its prints are drawn there.

Measured seam before the fix (carry disabled): ORT gap 0.66 m / 90 deg (270 wrapped), corte 0.84 m / 135 deg.
After: under 1 cm and 1 deg for 6 repeats each.

Falsification: Kit LoopCarryTests with carry disabled failed (24 issues, quoted gaps above), restored, pass.
App LearnSessionTests with `repeats += 0` failed wrappedRepeatStartsWhereThePreviousEnded x5, restored, pass.
Suites: Kit LoopCarryTests 3 tests pass 0 fail 0 skip. App DanceGuruTests 262 pass, 0 fail (last-test-summary shows no skips line).
DG-93: no launch failures in 3 app runs while holding the slot.
