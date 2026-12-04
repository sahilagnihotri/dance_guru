# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R3-1 | motion: DG-117 ballroom bob, then DG-122 citations | `Motion/CouplePoseSolver.swift`, `Motion/FootPath.swift`, `Motion/PoseDetail.swift`, `Motion/BodyPath.swift`, `Tests/.../Motion/` | workflow agent | in-progress | DG-117, DG-122 |
| R3-2 | content: room for DG-118, then DG-115 wording | `scripts/content/`, `Resources/steps/`, `Tests/.../Steps/` | workflow agent | in-progress | DG-115 (part of DG-118) |
| R3-3 | motion: DG-118 collect point curve, after R3-1 and R3-2 | same as R3-1 | workflow agent | queued | DG-118 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (round 1 done, round 2 closed, round 3 R3 rows, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
