# tasks.md: dispatch state

Last Updated: 2026-12-04

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| FIX-B | DG-94 ORT step 1 in CBMP, Step.endsTurnedBy comment | `scripts/content/author_steps_ballroom.py`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps/ballroom/`, `Packages/DanceGuruKit/Sources/DanceGuruKit/Steps/Step.swift`, ballroom tests | agent `ballroom-fix` | in-progress | DG-94 |
| FIX-A | DG-95 checker fixes: canDelete isolation, hint bounds, starter error tests, MicCapture stop first | `App/Sources/Music/{MusicLibrary,AudioCapture,SongRecordingModel,BeatTapModel}.swift`, `App/Sources/Practice/PracticeModel.swift`, `App/Sources/Audio/`, `Packages/DanceGuruAudio/`, their tests | agent `app-audio-fix` | in-progress | DG-95 |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`.
