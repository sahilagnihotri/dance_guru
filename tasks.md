# tasks.md: dispatch state

Last Updated: 2026-12-02 (late)

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

| FIG | DG-42 knee clearance, DG-44 wider open embrace and open ochos, DG-46 arms forming the embrace | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, `Packages/DanceGuruKit/Tests/` (motion and rig tests), `App/Sources/Figures/`, `App/UnitTests/HumanFigureTests.swift`, `App/UnitTests/FigureRenderTests.swift`, `agent-notes/fig.md` | workflow worker (Opus) | queued | DG-42, DG-44, DG-46 (arms) |
| LES | DG-46 milonga and vals walk lessons, StepListView overlay, DG-43 walk extension as a data note | `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Steps/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/StepTechniqueTests.swift`, `scripts/content/`, `App/Sources/Learn/StepListView.swift`, `App/UnitTests/StepListTests.swift`, `agent-notes/les.md` | workflow worker | queued | DG-46 (lessons), DG-43 (partly) |
| UIT | DG-45 one UI test run at a time on its own simulator | `scripts/dev/`, `agent-notes/uit.md` | workflow worker | queued | DG-45 |
| MUS-A | DG-48 orphan songs, DG-47 background recording and engine restart | `App/Sources/Music/`, `Packages/DanceGuruStore/`, `App/Info.plist`, `App/UnitTests/Music*`, `App/UITests/MusicUITests.swift`, `agent-notes/mus-a.md` | workflow worker | queued | DG-47, DG-48 |
| LAT | DG-49 rhythm output latency and the IO buffer | `App/Sources/Audio/`, `App/Sources/Practice/`, `App/UnitTests/PracticeTimelineTests.swift`, `App/UnitTests/MusicSongPlayerTests.swift`, new `App/UnitTests/Rhythm*`, `agent-notes/lat.md` | workflow worker | queued | DG-49 |
| MUS-B | DG-50 trim, tap to correct, live naming, Apple Music (after MUS-A and LAT) | same as MUS-A plus `App/Sources/Practice/`, `Packages/DanceGuruAudio/`, `agent-notes/mus-b.md` | workflow worker | queued | DG-50 |

UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
