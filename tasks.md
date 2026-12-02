# tasks.md: dispatch state

Last Updated: 2026-12-02 (night)

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

| R1 | Round 1 (DG-42, 44, 45, 46, 47, 48, 49, 50): commits 5bab648..8c3b8b6, pushed | n/a | workflow wpn6g2jo0 | awaiting-verification: workers report 16/16 UI, 177 app unit, 134+57+14 package, 0 skipped; main session re-run still owed | DG-42 (part), DG-45, DG-46, DG-48, DG-49 (part), DG-50 |
| MUS-C | Round 2 music: tap sheet stops at song end, test the real MicCapture.start, mark restart seam, trim keeps a tapped grid, recording id on live matches, Settings list of recordings not in the library, Practise by listening starts listening | `App/Sources/Music/`, `App/Sources/Practice/`, `App/Sources/RootView.swift`, `App/Sources/SettingsView.swift`, `App/UnitTests/Music*`, `App/UnitTests/PracticeTimelineTests.swift`, `App/UITests/MusicUITests.swift`, `agent-notes/mus-c.md` | workflow wfahmjmwg (Sonnet) | in-progress | review findings 1, 2, 5 to 9 |
| UIT-B | Round 2 ui-test.sh: lock in DerivedData, fail when mkdir cannot work, atomic stale takeover, EPERM counts as alive, one fixed derived data path | `scripts/dev/`, `agent-notes/uit.md` | workflow wfahmjmwg (Sonnet) | in-progress | review findings 3, 4 |
| FIG-B | Round 2 rig: forward torso lean so the open embrace can stand about 0.50 m; find the line in the renders | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, motion and rig tests, `tango.lesson.embrace.open.json`, `App/Sources/Figures/`, figure app tests, `agent-notes/fig.md` | workflow wfahmjmwg (Opus) | in-progress | DG-44 |
| STEPS | Round 2 data: floor plans of basic8, crosswalk, rebote, giro.left, vals.turn so legs keep 0.06 m | `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/`, `scripts/content/`, `LegClearanceTests.swift`, `StepTechniqueTests.swift`, `agent-notes/steps.md` | workflow wfahmjmwg (Sonnet) | in-progress | DG-42 (rest) |

UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
