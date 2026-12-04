# app-r9

## 2026-12-04: round 9 app items

- DG-142: `CoupleScene.human(sequence:atBeat:...)` in CoupleView.swift fits, grounds, then takes the embrace from the grounded poses; `update` calls it. Test `HandHoldTests.handTargetsFollowTheGroundedBodies` scans a generated ballroom sequence (advanced, 4 phrases, seed 7) every 0.05 beat with `HumanRig.for(role)` rigs.
  - Measured: largest pelvis raise 0.0829 m at beat 44.2; the hand targets rise up to 0.0829 m with grounding.
  - Falsified: embrace taken from the fitted poses before grounding (the old order) failed 5 expectations (all four hands off, and no hand rose). Restored: HandHoldTests, HumanFigureTests and FigureRenderTests 26 of 26 passed on My Mac.
- DG-137: new `StepIssue.halfTurnWithoutPivot(index:)`: a leader movement whose torso turns half a turn (within 0.5 degree) with his pivot within 0.5 degree of zero. `wrapped(_:)` factored out of `dancedTurn`. A movement past half a turn with no pivot still reads the short way round: the content holds only the end facing, so there is nothing else to read; a declared long way turn is then reported as `turnDiffersFromDanced` (pinned in `turnPastHalfWithoutPivotReadsTheShortWay`, which documents the limit and passes on the old code too).
  - Bundled content: `bundledStepsHaveNoIssues` stays green, so no bundled movement is a no pivot half turn.
  - Falsified: the append replaced by a no-op, `halfTurnWithoutPivotIsReported` failed 2 expectations (both declared directions); restored, StepValidatorTests and BundledStepsTests 37 of 37 passed.
- DG-136 (scripts/dev/ui-test.sh), measured with /bin/bash 3.2.57, the only bash on this machine:
  - With no TERM trap, bash dies at once on TERM, still runs the EXIT trap and exits 143, even with a foreground child (0 s against a 3 s sleep). So the 'exit 143' TERM trap was redundant for cleanup and was the reason a TERM waited for xcodebuild. Removed.
  - xcodebuild now runs as a background child with `wait`, so the INT trap fires at once; the exit trap stops xcodebuild (TERM, then KILL after DG_UI_STOP_GRACE, default 10 s, unsourced) before deleting the simulator. Lock polling uses `sleep & wait` for the same reason.
  - INT to a script started as a plain background job of a non interactive shell stays ignored: bash ignores INT there from the start and a trap cannot undo it. Documented in the header as a limit; TERM covers that case.
  - SIGKILL inside reap_stale_claim: reaping is now recursive, a claim on a claim whose claimant is dead is reaped one level deeper, up to 8 levels, and only past that the hint asks for removal by hand.
  - New self tests 17 (TERM to a plain background job, INT under set -m, FAKE_SLEEP 30: exit within 5 s, fake xcodebuild logged its TERM and is gone, simulator deleted, lock gone) and 18 (three nested dead claims reaped, run completes, nothing left). Only the fake xcrun and xcodebuild on PATH and a temporary HOME are reachable.
  - Falsified: against the pre change script both 17 cases took 30 s and 18 printed the hint and was killed by the watchdog (rc 137, three paths left); with `stop_xcodebuild` removed from cleanup both 17 cases failed (fake xcodebuild left running). Current script: 30 of 30 passed.
