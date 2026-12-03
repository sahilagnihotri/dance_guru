# tasks.md: dispatch state

Last Updated: 2026-12-03

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| GAPS-W1A | DG-88 rock turn shape, DG-87 sourced hold and step lengths | `scripts/content/author_steps_ballroom.py`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, ballroom tests | workflow `ballroom-shape` | queued | DG-87, DG-88 |
| GAPS-W2 | Figures that may end turned (engine for DG-86 and DG-85) | DanceGuruKit sources outside `Resources/steps` and `Music`, `App/Sources/Learn/`, their tests | workflow `turned-figures` | queued | part of DG-85, DG-86 |
| GAPS-W1B | Open reverse turn, alignments, corte corner turn, CBMP (after W1A and W2) | same as W1A | workflow `ballroom-turns` | queued | DG-85, DG-86 |
| GAPS-W3 | Style labels, tempo range, song style defaults and filtering | `App/Sources/Practice/`, `App/Sources/Music/` except `AudioCapture.swift`, `Packages/DanceGuruStore/`, their tests | workflow `app-style` | queued | DG-89, DG-90, DG-91 |
| GAPS-W4 | Ballroom beat template, audio session off the main thread | `Packages/DanceGuruAudio/`, `App/Sources/Audio/`, `App/Sources/Music/AudioCapture.swift` | workflow `beat-audio` | queued | DG-92 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
