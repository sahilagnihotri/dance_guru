# tasks.md: dispatch state

Last Updated: 2026-12-02

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |
| DG-30/31 | Clothes, hair (DG-29 done 32032c8) | `App/Sources/Figures/`, `App/UnitTests/HumanFigureTests.swift`, `App/UnitTests/FigureRenderTests.swift`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/HumanRig.swift`, `HumanRetarget.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/HumanRetarget*`, `scripts/figures/` | main session | in-progress | DG-30, DG-31 |
| DG-32 | Smoother movement | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/CouplePoseSolver*` | worker solver | queued | DG-32 |
| DG-33 | More steps | `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Step*` | worker steps | queued | DG-33 |
| DG-34 | Speed control on screen | `App/Sources/Learn/LearnView.swift`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Playback/PlaybackClock.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/PlaybackClock*`, `App/UITests/SpeedControlUITests.swift` | worker speed | queued | DG-34 |

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
