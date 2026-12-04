# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R2-1 | feet: DG-108 ranks 9, 7, 3, 8, 2, then 1 | `Motion/CouplePoseSolver.swift`, `Motion/FootPath.swift`, `Tests/DanceGuruKitTests/Motion/CouplePoseSolverTests.swift`, new `Tests/.../Motion/Feet*Tests.swift` | workflow agent | in-progress | DG-108 |
| R2-2 | body: DG-108 ranks 6, 11 | `Motion/BodyPath.swift`, `Motion/SequenceEmbrace.swift`, new `Tests/.../Motion/BodyPath*Tests.swift` | workflow agent | in-progress | DG-108 |
| R2-3 | pose detail: DG-108 ranks 5, 10 (foot pitch, head) | new `Motion/PoseDetail.swift`, new `Tests/.../Motion/PoseDetail*Tests.swift`, `App/Sources/Figures/` (existing files) | workflow agent | in-progress | DG-108 |
| R2-4 | content: clearance margins for rank 1, DG-96, DG-111 | `scripts/content/`, `Resources/steps/`, `Tests/.../Steps/` except StepValidatorTests | workflow agent | in-progress | DG-96, DG-111 |
| R2-5 | sequence: DG-112, DG-115 | `Sequence/`, `Tests/.../Sequence/` | workflow agent | in-progress | DG-112, DG-115 |
| R2-6 | audio: DG-109 | `Packages/DanceGuruAudio/`, `scripts/audio/` | workflow agent | in-progress | DG-109 |
| R2-7 | learn loop edges: DG-113 | `App/Sources/Learn/`, Learn tests in `App/UnitTests/`, `Playback/` | workflow agent | in-progress | DG-113 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (round 1 done, round 2 R2 rows, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
