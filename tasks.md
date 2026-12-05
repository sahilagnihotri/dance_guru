# tasks.md: dispatch state

Last Updated: 2026-12-05

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R11-1 | solver-r11: collect, pivot, then step out timing (DG-138 marks, short crosses, pivots), then the five step's pivoting standing foot conflict (DG-123) | `Motion/CouplePoseSolver.swift`, `Tests/.../Motion/CouplePoseSolverTests.swift`, `Tests/.../Motion/Solver*Tests.swift`, `Tests/.../Steps/OwnFeetClearanceTests.swift`, `agent-notes/solver-r11.md` | agent solver-r11 | in-progress | DG-138 (part), DG-123 (part) |
| R11-2 | content-r11: bundle the five step (DG-123, DG-160 ruled yes): fix its remaining failures, replace noAdvancedContentInReleaseOne, register it | `scripts/content/`, bundled step JSON, `Sequence/SequenceGenerator.swift`, `Tests/.../Steps/BundledStepsTests.swift`, `Tests/.../Steps/BallroomFigureTests.swift`, `Tests/.../Motion/FeetMotionTests.swift`, `Tests/.../Sequence/`, `agent-notes/content-r11.md` | agent content-r11 | in-progress | DG-123 |
| R11-3 | app-r11: DG-162 app suite rerun on My Mac, then the Advanced level tests once the five step is bundled | `App/`, `agent-notes/app-r11.md` | agent app-r11 | in-progress | DG-162, DG-123 (app part) |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
