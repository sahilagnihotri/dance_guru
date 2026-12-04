# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R5-1 | motion: DG-117 no heel room for a foot whose asked release is a toe release (the ball then heel rock), keep the bob gains | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/` | workflow agent | in-progress | DG-117 (part) |
| R5-2 | content: DG-127 side step via that does not cross his own heel, plus an own feet test | `scripts/content/author_steps_ballroom.py`, ballroom JSON (generated), `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/` except StepValidatorTests.swift | workflow agent | in-progress | DG-127 |
| A-1 | app: DG-57 count test seam, DG-128 merge at root, DG-75 single migration call, DG-134 capture test bound, stale comments | `App/Sources/Music/`, SettingsView, root view, CoupleView (migration call only), touched `App/Tests/`, `App/UITests/OutfitSettingUITests.swift` (comment), `scripts/figures/check-paint-clothes.sh` (comment) | app-b2 agent | in-progress | DG-57, DG-128, DG-134 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
