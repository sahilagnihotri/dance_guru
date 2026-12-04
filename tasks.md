# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R8-1 | solver: DG-152 speed step test, DG-153 cache key test, DG-149 rock turn leader mv1 bow, then DG-138 crosses lifted over | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver*.swift`, `Motion/FootPath.swift`, `Tests/DanceGuruKitTests/Steps/OwnFeetClearanceTests.swift`, `Tests/DanceGuruKitTests/Motion/CouplePoseSolverTests.swift`, `Tests/DanceGuruKitTests/Motion/FeetMotionTests.swift` | workflow agent solver-r8 | in-progress | DG-152, DG-153, DG-149, DG-138 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
