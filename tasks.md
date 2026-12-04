# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| FU-0 | distance-research: DG-87 sourced metres from the web | `agent-notes/distance-research.md` | workflow agent | in-progress | DG-87 |
| FU-1 | ballroom-figures: DG-87 numbers, DG-97, DG-98, DG-100, DG-99 | `scripts/content/author_steps_ballroom.py`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/BallroomFigureTests.swift` | workflow agent | queued after FU-0 | DG-97, DG-98, DG-99, DG-100, DG-85, DG-87 |
| FU-2 | validator: DG-102 | `Packages/DanceGuruKit/Sources/DanceGuruKit/Steps/StepValidator.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/StepValidatorTests.swift` | workflow agent | in-progress | DG-102 |
| FU-3 | learn-loop: DG-101 | `App/Sources/Learn/`, Learn tests in `App/UnitTests/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Playback/` | workflow agent | in-progress | DG-101 |
| FU-4 | beat-data: DG-92 on the Ballroom dataset | `Packages/DanceGuruAudio/`, `scripts/audio/`, `.gitignore` | workflow agent | in-progress | DG-92 |
| FU-5 | movement-audit then movement-engine: DG-108, DG-96 engine part | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Steps/Step.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/`, `StepTechniqueTests.swift` | workflow agent | in-progress | DG-108, DG-96 |
| FU-6 | alignment: DG-103, after FU-1 | `Packages/DanceGuruKit/Sources/DanceGuruKit/Sequence/`, its tests, then FU-1 paths | workflow agent | queued | DG-103 |
| FU-7 | ort-outside: DG-96 content, after FU-1 and FU-5 | FU-1 paths | workflow agent | queued | DG-96 |
| FU-8 | song-retag: DG-106, change a saved song's style | `App/Sources/Music/` except AudioCapture.swift, Music tests in `App/UnitTests/` | workflow agent | in-progress | DG-106 |
| FU-9 | ui-tests: DG-105 new UI tests, DG-74 falsification kit for Sahil | `App/UITests/`, `scripts/dev/ui-falsify/`, `agent-notes/ui-tests.md` | agent `ui-tests` | awaiting-verification: tests 286f49c, scripts 4140b80, needs Sahil UI run | DG-105, DG-74 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md`. Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
