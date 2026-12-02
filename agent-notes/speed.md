# speed worker (DG-34)

- Speed range is now 0.1...1.25. Ladder `PlaybackClock.speedSteps` = 10, 25, 50, 75, 100, 125%; `slower(than:)` and `faster(than:)` snap off-ladder values to the neighbouring step and stop at the ends.
- The Learn stage has a bar under the 320 pt figures: play/pause, minus, percentage, plus (`learn.play`, `learn.slower`, `learn.speedValue`, `learn.faster`). The old slider and the play row far down the scroll view were removed as redundant. Minus/plus disable at the ends.
- `learn.speedValue` exposes label "Speed" and value "N percent" (read `.value` in UI tests, not `.label`).
- Other users checked: LearnSession default 0.5 (on the ladder), FloorModeView only reads `clock.speed`. No change needed.
- Falsified: package step test fails when the lower clamp is wrong; UI test fails when the slower button does nothing. Old clamp test encoded the 0.25...1.0 range and was updated.
- Open: xcresulttool is blocked in the sandbox, so UI failure details are not readable here; diagnosed by reasoning.
