# tasks.md: dispatch state

Last Updated: 2026-12-03

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |
| DG63-DRESS | Follower tango dress with a leg slit | `scripts/figures/`, `App/Sources/Figures/Models/HumanFollower.usdz`, `App/UnitTests/HumanFigureTests.swift` (dress test only) | main session | in-progress | DG-63 |
| DG64-HANDS | Joined hands hold each other | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/HumanRig.swift`, `HumanRetarget.swift`, `App/Sources/Figures/HumanFigure.swift`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/HumanRigTests.swift`, `App/UnitTests/HumanFigureTests.swift` (hand tests only), `agent-notes/hands.md` | worker hands | in-progress | DG-64 |
| DG65-RES | Research footwork for the new steps and what the step format cannot yet express | none (read only) | research workflow | in-progress | DG-65, DG-66 |

UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
