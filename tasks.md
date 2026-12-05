# tasks.md: dispatch state

Last Updated: 2026-12-05

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R12-S | Own feet routes (all tried and rejected, DG-138), DG-70 engine, DG-164, DG-171, DG-41 arc exit | `Motion/CouplePoseSolver.swift`, `Motion/FootPath.swift`, their tests, `Tests/.../Steps/OwnFeetClearanceTests.swift`, `Steps/Step.swift` (freeLeg), `agent-notes/solver-r12.md` | solver-r12 (Opus) | in-progress: DG-41 arc exit smoothing; verified by gate: 4edc263, adbde33, fc937ca | DG-41 |
| R12-P | Pace floor at turn backs (DG-161), routed collect test (DG-165) | (released) | path-r12 (Opus) | verified: 0e43604, 2dbfd75, 7567a26; main falsified with the round 11 FootPath | DG-161, DG-165 |
| R12-B | Skirt, heel kit side, skeleton shoulder reach gate; now clearElbow, hand slide, DG-175, outside ORT arms | `Motion/BodyPath.swift`, `PoseDetail.swift`, `HumanRetarget.swift`, `HumanRig.swift`, `SequenceEmbrace.swift`, `Motion/Skirt.swift`, their tests, `FeetMotionTests.swift`, `LegClearanceTests.swift`, App figure code, `agent-notes/body-r12.md` | body-r12 (Opus) | in-progress; verified by gate: 6de7ee1, 419f9da, d76cc5c, 3c5df46, fa52c17, 92b2237 | DG-175, DG-163 arms, DG-96 arms |
| R12-C | Ballroom marks, travel and landing tests, DG-172, sanguchito hand, swivel prep; now DG-174 sacada hand, then DG-111 steps 6 and 7 | `scripts/content/`, `Resources/steps/`, `Tests/.../Steps/*` except OwnFeetClearanceTests, `agent-notes/content-r12.md` | content-r12 (Opus) | in-progress; verified by gate: 34f4be9, 2ceb14a, 47294bc, 7521547, 1c720ec, 43cb42c | DG-174, DG-111, DG-163 |
| R12-A | Files import picker UI test, Music UI tests | (released) | app-r12 (Sonnet) | verified: b2154da; MusicUITests 13 of 13 and three falsifications by main | DG-105, DG-130, DG-50 part |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
