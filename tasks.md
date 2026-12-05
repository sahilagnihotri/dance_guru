# tasks.md: dispatch state

Last Updated: 2026-12-05

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R12-S | Own feet rows (crosses, marks, ochos, untraced), tango hook and ballroom pelvis margin | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver.swift`, `Tests/.../Motion/Solver*Tests.swift`, `CouplePoseSolverTests.swift`, `Tests/.../Steps/OwnFeetClearanceTests.swift`, `agent-notes/solver-r12.md` | solver-r12 (Opus) | in-progress: 9f3ceb7, 3d5084e, 11e9f42 verified by gate; now DG-41, then hands CouplePoseSolver to body-r12, DG-166 in its export | DG-138, DG-41 |
| R12-P | Pace floor at turn backs (DG-161), routed collect test (DG-165) | (released) | path-r12 (Opus) | verified: 0e43604, 2dbfd75, 7567a26; main falsified with the round 11 FootPath | DG-161, DG-165 |
| R12-B | DG-117 ballroom level: per pair thigh floor, then standing sink. Done: DG-28, 72, 120 part, 125 | `Motion/BodyPath.swift`, `PoseDetail.swift`, `HumanRetarget.swift`, `HumanRig.swift`, `SequenceEmbrace.swift`, their tests, `Tests/.../Motion/FeetMotionTests.swift`, `Tests/.../Motion/LegClearanceTests.swift`, App human figure code, `agent-notes/body-r12.md`; CouplePoseSolver.swift after solver-r12 hands it over | body-r12 (Opus) | in-progress (DG-28, 72, 125 verified) | DG-117 |
| R12-C | More ballroom figures and chain rules, ORT outside, rock turn, crosswalk, giro, research based steps, ocho milonguero gap | `scripts/content/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `Tests/.../Steps/*` except OwnFeetClearanceTests, `agent-notes/content-r12.md` | content-r12 (Opus) | in-progress | DG-163, DG-96, DG-111, DG-62, DG-60, DG-40, DG-84 |
| R12-A | Files import picker UI test, Music UI tests | (released) | app-r12 (Sonnet) | verified: b2154da; MusicUITests 13 of 13 and three falsifications by main | DG-105, DG-130, DG-50 part |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
