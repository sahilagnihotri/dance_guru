# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| GAPS-W1A | DG-88 rock turn shape, DG-87 sourced hold and step lengths | `scripts/content/author_steps_ballroom.py`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, ballroom tests | workflow `ballroom-shape` | awaiting-verification: DG-88 done, DG-87 partial (2f45af3, a1419d6) | DG-87, DG-88 |
| GAPS-W2 | Figures that may end turned (engine for DG-86 and DG-85) | DanceGuruKit sources outside `Resources/steps` and `Music`, `App/Sources/Learn/`, their tests | workflow `turned-figures` | awaiting-verification (040bbaf, 926e2d3) | part of DG-85, DG-86 |
| GAPS-W1B | Open reverse turn, alignments, corte corner turn, CBMP (after W1A and W2) | same as W1A | workflow `ballroom-turns` | in-progress | DG-85, DG-86 |
| GAPS-W3 | Style labels, tempo range, song style defaults and filtering | `App/Sources/Practice/`, `App/Sources/Music/` except `AudioCapture.swift`, `Packages/DanceGuruStore/`, their tests | workflow `app-style` | awaiting-verification (8fd289f, 52b628d, 4f792fb) | DG-89, DG-90, DG-91 |
| GAPS-W4 | Ballroom beat template, audio session off the main thread | `Packages/DanceGuruAudio/`, `App/Sources/Audio/`, `App/Sources/Music/AudioCapture.swift` | workflow `beat-audio` | awaiting-verification: DG-92 done (b9a6f7b), starters added (e118ae6) | DG-92 |
| GAPS-W5 | App call sites use the off main audio starters (setActive warning) | `App/Sources/Practice/PracticeModel.swift`, `App/Sources/Music/SongRecordingModel.swift`, `App/Sources/Music/SongDetailView.swift`, `App/Sources/Music/BeatTapModel.swift`, `App/UnitTests/MusicBeatTapTests.swift`, their unit tests | agent `audio-callsites` | awaiting-verification (88fb8fe, 6d79dba, 3e9e0a5; app unit 249 passed, 0 skipped) | GAPS-W4 follow up |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
