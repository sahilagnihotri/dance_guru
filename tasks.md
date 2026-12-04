# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R5-1 | motion: DG-117 no heel room for a foot whose asked release is a toe release (the ball then heel rock), keep the bob gains | `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/`, `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/` | workflow agent | in-progress | DG-117 (part) |
| R5-2 | content: DG-127 side step via that does not cross his own heel, plus an own feet test | `scripts/content/author_steps_ballroom.py`, ballroom JSON (generated), `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Steps/` except StepValidatorTests.swift | workflow agent | in-progress | DG-127 |
| B-1 | audio: DG-124 bar phase, then DG-110 licence research | `Packages/DanceGuruAudio/`, `scripts/audio/` | workflow agent | in-progress | DG-124, DG-110 |
| B-2 | validator: DG-114 turns over 180 degrees | `Steps/StepValidator.swift`, `Tests/.../Steps/StepValidatorTests.swift` | workflow agent | in-progress | DG-114 |
| B-3 | app data: DG-75 outfit into UserSettings, DG-54 merge on sync, DG-57 count test | `Packages/DanceGuruStore/`, `App/Sources/SettingsView.swift`, `App/Sources/Figures/Outfit.swift`, `App/Sources/Figures/CoupleView.swift` (outfit reads only), `App/Sources/Learn/`, `App/Sources/Practice/` (outfit reads only), `App/UnitTests/` | workflow agent | in-progress | DG-75, DG-54, DG-57. appdata-b asked to also own `App/Sources/Music/UnlistedRecordingsView.swift` and `UnlistedRecordings.swift` (a seam for the DG-57 test, a call site for the DG-54 merge). Not answered while the workflow runs (a reply would fork it), so it keeps them off limits. Nobody else owns them: wire them in after the workflow closes. |
| B-4 | scripts: DG-56 ui-test.sh traps, DG-39 outfit texture check, DG-76 note beside the usdz | `scripts/dev/`, `scripts/figures/`, `App/Sources/Figures/Models/` (docs only) | workflow agent | in-progress | DG-56, DG-39, DG-76 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
