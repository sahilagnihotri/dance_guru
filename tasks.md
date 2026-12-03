# tasks.md: dispatch state

Last Updated: 2026-12-03

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| DG71-PICKER | Dance, style and level header on Learn and Practice | `App/Sources/Learn/StepListView.swift`, `App/Sources/Practice/PracticeView.swift`, new `App/Sources/Common/DancePicker.swift` (or an existing shared file), `App/UnitTests/StepListTests.swift`, picker unit and UI tests, `agent-notes/picker.md` | worker picker | awaiting-verification: unit 15 of 15 rerun by main; UI tests owed (DG-74); Settings pickers and EndToEndUITests move after outfits | DG-71 |
| DG66-BALLROOM | Ballroom tango as its own dance with its figures | `Packages/DanceGuruKit/Sources/DanceGuruKit/Music/`, rhythm and meter code, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, `scripts/content/author_steps_ballroom.py`, `BundledStepsTests`, `App/Sources/Learn/LearnSession.swift`, `App/Sources/Practice/PracticeTimeline.swift`, music style switches, `agent-notes/ballroom.md` | worker ballroom | in-progress | DG-66 |
| DG67-OUTFITS | Dress and shoe choices in Settings, classic dress kept | `scripts/figures/`, `App/Sources/Figures/`, `App/Sources/SettingsView.swift`, `App/Resources/Outfits/`, `App/UnitTests/FigureRenderTests.swift`, `App/UnitTests/OutfitTests.swift`, `App/UITests/OutfitUITests.swift`, `agent-notes/outfits.md` | worker outfits | in-progress | DG-67 |
| DG65-TURNS | Giro right, media luna, ocho milonguero, salida cruzada, baldosa, traspie variants | `scripts/content/author_steps.py`, new step JSON it writes, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/` giro tests, `agent-notes/steps-turns.md` | worker steps-turns | in-progress | DG-65 (part) |
| DG65-SACADA | Parada, sacada, sanguchito | `scripts/content/author_steps_sacada.py`, new step JSON it writes, `agent-notes/steps-sacada.md` | worker steps-sacada | in-progress | DG-65 (part) |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
