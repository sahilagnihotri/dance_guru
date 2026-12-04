# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R6-1 | motion: DG-117 follower bob in walks and promenade, DG-140 test for the room fade, DG-141 mannequin jump in ballroomGroundingNeverJumps | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/` | workflow agent | in-progress | DG-117, DG-140, DG-141 |
| R6-2 | solver: DG-138 free foot swings beside, not through, its own standing foot (one track straight swing) | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver*.swift` only after R6-1 commits, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/OwnFeetClearanceTests.swift` | workflow agent (after R6-1) | queued | DG-138 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
