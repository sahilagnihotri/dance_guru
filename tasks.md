# tasks.md: dispatch state

Last Updated: 2026-12-03

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| DG66-BALLROOM | Ballroom tango as its own dance with its figures | `Packages/DanceGuruKit/Sources/DanceGuruKit/Music/`, rhythm and meter code, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, `scripts/content/author_steps_ballroom.py`, `BundledStepsTests`, `App/Sources/Learn/LearnSession.swift`, `App/Sources/Practice/PracticeTimeline.swift`, music style switches, `agent-notes/ballroom.md` | workflow ballroom (research, implement, 3 verifiers, fix) | in-progress 2026-12-03 15:45; also owns `App/Sources/DancePicker.swift`, `App/UITests/EndToEndUITests.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Music/StyleNamesTests.swift`, `agent-notes/ballroom*.md` | DG-66 |
| DG65-TURNS | Milonga traspie box and back (rest committed) | `scripts/content/author_steps.py`, new step JSON it writes, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/` giro tests, `agent-notes/steps-turns.md` | steps-turns stalled and told to stop 15:41; workflow agent `traspie` takes over, also owns the two `milonga.traspie.{box,back}.json` | in-progress | DG-65 (part) |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
