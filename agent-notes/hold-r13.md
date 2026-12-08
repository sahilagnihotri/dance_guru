# hold-r13 notes

## 2026-12-08: body-r13's batch (DG-175, DG-178, R5/DG-96) finished

Main's kit run on c53e62a plus body-r13's diff had 3 failures: the DG-178 known issue no longer recorded, and
R9 (d) at tango.sanguchito beat 8.129 (1.0102 of the way from his left shoulder to her right) in both
HumanRigTests.joinedHandsMeetPalmToPalm and SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide.

### Root cause of the (d) break (probe in an export, tango.sanguchito, 32 frames)

| placement | push out of chests | max (d) | beat | shallowest chest depth |
|-----------|--------------------|---------|------|------------------------|
| estimated shoulders (HEAD) | off | 0.9996 | 8.129 | 0.747 (beat 4.97) |
| estimated shoulders | on | 0.9996 | 8.129 | 1.000 (pushed 0.039 m) |
| skeleton shoulders (DG-175) | off | 1.0102 | 8.129 | 1.027 |
| skeleton shoulders | on | 1.0102 | 8.129 | 1.027 (pushed 0) |

So the shoulder switch (DG-175) broke (d), not the push out: from the skeleton's shoulders the hold, still put
`holdOut` 0.28 m beyond his left shoulder, lands past her right shoulder along the line between them when she
stands close at his left in the sandwich. HEAD already sat at 0.9996 there, a hair inside. The same switch is
what clears DG-178: from the skeleton's shoulders no frame of couples() needs pushing (0 of 1696).

### Fix

`HumanRetarget.joinedHands` keeps the palms' middle on the stretch between his left shoulder and her right one,
seen from above (R9: "in the middle between the two bodies", Dance Central embrace, closed to open), moving the
hold along that line only, Argentine hold only (the ballroom hold's `out` is its own sourced place, DG-72). It
runs after the reach pull and before the chest push in each of the 4 passes. It reports `keptBetween` (5 of
1696 frames move); `joinedHandsComeInOnlyToKeepTheArmsInReach` treats those like `pushedOut` frames. No bound
moved: (d) stays [0, 1], the 0.06 number stays printed only (minimum now 0.023 m, tango.parada beat 4.19).

After: sanguchito (d) 0.172 to 0.999999; library (d) 0.109 (giro.left) to 0.999999; shallowest chest 1.027
(sanguchito beat 4.97); open side at least 0.108 m.

### Tests added

- `HumanRigTests.joinedHandsStayOutOfTheChestsFromGivenShoulders`: the chest push is dead code from the skeleton's
  shoulders, but the app hands the embrace its own shoulders, so the guard is checked from the estimated ones
  (sanguchito beat 4.97: 0.747 deep without it, 1.0 with it, 1 of 32 frames pushed).
- `HumanRigTests.embracePlacesFromTheSkeletonsShouldersByDefault`: nothing else in the kit pinned DG-175 once the
  guards were in (with `shoulders` back on the estimate every other rig and sacada test passed). Default embrace
  equals the skeleton shoulder embrace to 1e-9; with the estimate it is 0.121 m off (sacada beat 5.81). The
  estimate sits up to 0.111 m off his skeleton's shoulders, not the 8 cm DG-173 recorded.
- `leanCarriesTheShouldersForward` (body-r13's rewrite) passes with either shoulders (estimate: 0.0630 forward,
  0.0055 down; skeleton: 0.0637 forward, 0.0013 up), so it does not pin DG-175 on its own.

### Falsifications (export hold-r13-4, commit A files, each reverted then restored)

- Chest push off: joinedHandsStayOutOfTheChestsFromGivenShoulders fails (0.747, 0 pushed). Restored: passes.
- Between clamp off: joinedHandsMeetPalmToPalm and holdSitsBetweenThemOnTheOpenSide(sanguchito) fail at 1.0102.
  Restored: pass.
- `shoulders` back to the estimate: embracePlacesFromTheSkeletonsShouldersByDefault fails (0.121 m). Restored: passes.
- Open embrace hand slide off: embraceReachesFromTheGivenShoulders fails (back hand 0.0555 m, bound 0.05,
  sanguchito beat 4.06). Restored: passes.
- Open embrace slideRound off: backArmsWrapRoundThePartner fails (his forearm 0.941 into her chest, sacada beat 5.81).
  Restored: passes.

### Gates

- Whole tree (export hold-r13-3): kit 310 tests, 0 failed, 0 skipped, 93 known issues.
- Commit A alone on HEAD (export hold-r13-4, before the two new tests): 309 tests, 0 failed, 0 skipped, 92 known.
- Commit A alone on HEAD c53e62a with the two new tests (export hold-r13-5): 311 tests, 0 failed, 0 skipped, 92 known.
- Commit A landed as 38039a3 (HEAD had moved only in docs since c53e62a: knee-r13's notes, TODO.md, tasks.md).

### Commit B: R5 option (A) for DG-96

- Added `OutsideReverseTurnHoldTests.sequenceTurnsHerChestOnlyInTheBallroomHold`: the sequence level turn the
  app calls (`closedPositionUpperBody(sequence:atBeat:)`) equals the pose rule in the fixture (38 of 64 frames
  turned) and leaves tango.walk unchanged. Nothing covered the blend before.
- Falsified: `closedPositionUpperBody` made a no-op: upperBodiesStayInClosedPosition fails ("her chest turned
  away" in 43 frames; that check is the rule's own definition, the hand, knuckle and joined hold checks pass
  without the turn too, and reach misses rise from 7 to 9 frames inside the known issue). Restored: passes.
  Sequence weight forced to 0: sequenceTurnsHerChestOnlyInTheBallroomHold fails in 43 frames. Restored: passes.
- Gate on 38039a3 plus the B files (export hold-r13-6): kit 313 tests, 0 failed, 0 skipped, 93 known issues.
- Commit B landed as ea9e409.
- App unit suite on ea9e409 (slot hold-r13, export hold-r13-app, xcb-main-bis): 286 tests in 40 suites passed,
  xcodebuild exit 0, no failures or skips in the result bundle. Gates CoupleView's call; no app test checks the
  turned chest on screen.
