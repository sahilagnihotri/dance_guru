# tasks.md: dispatch state

Last Updated: 2026-12-03

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

| R1+R2 | Rounds 1 and 2: commits 5bab648..b1846d4, pushed | n/a | workflows wpn6g2jo0, wfahmjmwg | awaiting-verification: ui-b reports 18/18 UI, 194 app unit, 139+57+14 package, 0 skipped; Sahil's ui-test.sh run 18/18; main session app unit re-run owed | DG-45, DG-46, DG-48, DG-49, DG-50, DG-44 (code) |
| MUS-D | Round 3 music: Add back keeps a tapped beat, trim copy matches the outcome, Settings count refreshes after delete, clear tmp/UITestMusic on a -ui-testing launch, button identifiers not hidden by the row | `App/Sources/Music/`, `App/Sources/SettingsView.swift`, `App/UnitTests/Music*`, `agent-notes/mus-d.md` | workflow (Opus) | in-progress | round 2 review findings 1, 3, 4; ui-b suggestions |
| UIT-C | Round 3 ui-test.sh: put-back after a lost takeover race can nest or double hold the lock | `scripts/dev/`, `agent-notes/uit.md` | workflow (Opus) | in-progress | round 2 review finding 2 |
| STEPS-B | Round 3 data: floor plans of basic8, crosswalk, rebote, giro.left, vals.turn so legs keep 0.06 m | `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `scripts/content/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/LegClearanceTests.swift`, `StepTechniqueTests.swift`, `agent-notes/steps.md` | workflow (Opus) | in-progress | DG-42 (rest) |
| UIT-RUN | After the three above: every UI suite once, plus the owed falsification of the unlisted test | `App/UITests/`, `agent-notes/ui.md` | workflow (Opus) | queued | |
UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
