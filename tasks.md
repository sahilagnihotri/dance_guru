# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R9-1 | solver: DG-149, DG-138 crosses, DG-139, DG-156, DG-151 | `Motion/CouplePoseSolver*.swift`, `Motion/FootPath.swift`, `Tests/.../Steps/OwnFeetClearanceTests.swift`, `Tests/.../Motion/CouplePoseSolverTests.swift`, FeetMotionTests lift and staccato tests | workflow agent solver-r9 | queued (after research) | DG-149, DG-138, DG-139, DG-156, DG-151 |
| R9-2 | motion: DG-150, DG-140, DG-141, DG-121, DG-116, DG-41, DG-119, DG-120 | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/` other files, `Tests/.../Motion/` other tests | workflow agent motion-r9 | queued (after research) | DG-150, DG-140, DG-141, DG-121, DG-116, DG-41, DG-119, DG-120 |
| R9-3 | app: DG-142, DG-137, DG-136, DG-132, DG-133 checklist | `App/`, `scripts/dev/ui-test.sh`, StepValidator, `BallroomTangoMeasuredAccents.swift` | workflow agent app-r9 | queued (after research) | DG-142, DG-137, DG-136, DG-132, DG-133 |
| R9-4 | content: DG-117 stride, DG-143, DG-79 to DG-83, DG-43, DG-44, DG-87, DG-40, DG-123 | `scripts/content/`, generated step JSON, `Tests/.../Steps/`, figure tests | workflow agent content-r9 (after R9-1 to R9-3) | queued | DG-117, DG-143, DG-79 to DG-83, DG-43, DG-44, DG-87, DG-40, DG-123 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
