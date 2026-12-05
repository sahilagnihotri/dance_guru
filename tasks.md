# tasks.md: dispatch state

Last Updated: 2026-12-05

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R12-S | Own feet rows (crosses, marks, ochos, untraced), tango hook and ballroom pelvis margin | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver.swift`, `Tests/.../Motion/Solver*Tests.swift`, `CouplePoseSolverTests.swift`, `Tests/.../Steps/OwnFeetClearanceTests.swift`, `agent-notes/solver-r12.md` | solver-r12 (Opus) | in-progress | DG-138, DG-41 |
| R12-P | Pace floor that drops only where the curve turns straight back; check the 150 to 179 degree band | `Motion/FootPath.swift`, `Tests/.../Motion/FootPathTests.swift`, `Tests/.../Motion/FeetMotionTests.swift`, `agent-notes/path-r12.md` | path-r12 (Opus) | in-progress | DG-161 |
| R12-B | Ballroom level, head angles by source, ballroom hold, real shoulders into the embrace | `Motion/BodyPath.swift`, `PoseDetail.swift`, `HumanRetarget.swift`, `HumanRig.swift`, `SequenceEmbrace.swift`, their tests (except files above), `App/Sources/**/Figure*`/`Human*` for DG-28, `agent-notes/body-r12.md` | body-r12 (Opus) | in-progress | DG-117, DG-120, DG-125, DG-72, DG-28 |
| R12-C | More ballroom figures and chain rules, ORT outside, rock turn, crosswalk, giro, research based steps, ocho milonguero gap | `scripts/content/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `Tests/.../Steps/*` except OwnFeetClearanceTests, `agent-notes/content-r12.md` | content-r12 (Opus) | in-progress | DG-163, DG-96, DG-111, DG-62, DG-60, DG-40, DG-84 |
| R12-A | Files import picker UI test, Music UI tests rerun | `App/UITests/`, `App/UnitTests/` , `agent-notes/app-r12.md` | app-r12 (Sonnet) | in-progress | DG-50, DG-105, DG-130 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
