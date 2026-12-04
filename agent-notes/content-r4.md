
## 2026-12-04 DG-127 side step room (content-r4)

Measured with a standalone harness (the kit sources at HEAD compiled with swiftc and the ClearanceMarginTests sampling, 0.05 beat steps, refit), because `swift test` cannot start here: the manifest compile fails with `sandbox-exec: sandbox_apply: Operation not permitted`, and `--disable-sandbox` fails writing xcbuilddata. Baseline matched the test: side step 0.0721 (beat 11.55, leader left thigh to follower right thigh), rock turn 0.0650 (beat 1.50), open reverse turn 0.0790.

Fix: one via point for his left on the rock turn's step 6 in the side step only (ROCK6_VIA_FROM_RIGHT = (0.05, 0.0) from his standing right foot). Marks unchanged. Closest approach now 0.0922 (beat 6.30, right shin to right shin). Grid: x 0.03 / 0.05 / 0.07 / 0.10 all 0.0922; y +0.03 0.0903, y +0.10 0.0793; x -0.10 0.0691; x -0.20 0.0391; follower via from her left 0.10 0.0792, -0.20 0.0828.

Regeneration: only ballroom.tango.side.step.json changed; the other six ballroom files are byte identical.

Rock turn (0.065): the minimum is at beat 1.5 in the opening left walk, his left shin to her standing left shin, a mark geometry (his left lands 0.06 m from her left in plan). Vias for either foot on the walk or on step 1, and ROCK1_TRACK 0.16 to 0.25, leave 0.0650 exactly. Only a mark change moves it: his landing 0.03 m further left of the right foot's line gives 0.0734 (min then moves to beat 9.55), but that takes the left off "on or across" the line (CBMP, de Boer walk_LF.html), so it is not a clearance adjustment. Verdict: it cannot reach 0.072 without changing a charted landing; it stays off the margin list. Needs a decision on the CBMP landing if wanted.

Test: sideStepKeepsRoomOverTheMargin (needs margined + 0.01 = 0.082). Falsification by harness number, not by swift test: JSON at HEAD gives 0.0721 (< 0.082, would fail), regenerated JSON gives 0.0922 (passes). The Swift test itself was not run.
