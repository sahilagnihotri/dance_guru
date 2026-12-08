# tasks.md: dispatch state

Last Updated: 2026-12-07

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R13-K | R3 knee relaxation try for DG-117 (bob limits stand) | export probes; tree edits to body files only after main commits DG-175; agent-notes/knee-r13.md | knee-r13 (Opus) | in-progress | DG-117 part |
| R13-H | DG-69 two shod body failures, sourced fix, heels stay off by default | export probes; tree edits to body files only after main commits DG-175; agent-notes/shod-r13.md | shod-r13 (Opus) | in-progress | DG-69 part |
| R13-S | R1 sourced collect route for the held own feet rows; cruzada contact allowance | Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/CouplePoseSolver*.swift, FootPath*.swift; Tests/DanceGuruKitTests/Motion/CouplePoseSolverTests.swift, SolverPelvisRateTests.swift; Tests/DanceGuruKitTests/Steps/OwnFeetClearanceTests.swift | solver-r13 (Opus) | stopped 2026-12-07; routes held (DG-138), see HANDOVER.md | DG-138, DG-4 part |
| R13-C | R2 rock turn CBMP step 5, R9 parada and ochos.forward chest gap plus SacadaFamilyTests floor, R7 sanguchito 225, R4 swivel bundle, R1 marks and closes | scripts/content/, Resources/steps/, Tests/DanceGuruKitTests/Steps/* except OwnFeetClearanceTests | content-r13 (Opus) | released: 1185dc7, 3360c9f, ca5ce1a gated (main 307 of 307, 0 skipped); DG-111, DG-163 swivel, giro pivots and shod content measured and held (agent-notes/content-r13.md) | DG-175 part, DG-178 found, DG-179 found |
| R13-B | R6 heels on screen, R9 skeleton shoulders and joined hold test, R5 outside partner frame (DG-96), R8 skirt sizes, R3 knee relaxation try | Motion/BodyPath, PoseDetail, HumanRetarget, HumanRig, SequenceEmbrace, Skirt, FootShape and their tests, FeetMotionTests, LegClearanceTests, App figure and outfit code, App/UnitTests figure tests | body-r13 (Opus) | stopped 2026-12-07; main gating its uncommitted DG-175, DG-178, DG-96 edits (kit run on DerivedData/main-r13a) | DG-69, DG-175, DG-96, DG-154 part, DG-117 part |
| R13-R | Research workflow: sourced values for DG-4/138 own feet marks, DG-69, DG-96, DG-111, DG-117, DG-163, DG-175 and the unsourced values | documentation/research/2026-12-07-round13-research.json, agent-notes/research-r13.md (main writes) | main (workflow) | verified: 9f4009b (16 agents, every claim fact checked; rulings R1 to R9 in agent-notes/research-r13.md) | DG-4 part, DG-138 inputs |
| R12-S | Own feet routes (all tried and rejected, DG-138), DG-70, DG-164, DG-171, DG-41 | (released) | solver-r12 (Opus) | verified: 4edc263, adbde33, fc937ca, f093ce6 (main falsified DG-41 with the old solver) | DG-70, DG-164, DG-171, DG-41 |
| R12-P | Pace floor at turn backs (DG-161), routed collect test (DG-165) | (released) | path-r12 (Opus) | verified: 0e43604, 2dbfd75, 7567a26; main falsified with the round 11 FootPath | DG-161, DG-165 |
| R12-B | Skirt, heel kit side, skeleton reach gate, clearElbow, chest ellipses, spine rule, hand slide; DG-175 measured | (released) | body-r12 (Opus) | verified: 6de7ee1, 419f9da, d76cc5c, 3c5df46, fa52c17, 92b2237, 8612cbf, f20a76d, f1a5299, b09e3fd | DG-38, DG-68, DG-169, DG-170, DG-173 part, DG-177, DG-176 part |
| R12-C | Ballroom marks, travel and landing tests, DG-172, sanguchito and sacada hands, swivel prep and handover; DG-111 and swivel m7/m8 held | (released) | content-r12 (Opus) | verified: 34f4be9, 2ceb14a, 47294bc, 7521547, 1c720ec, 43cb42c, b71cdfb; 84b60c8 to gate at round close | DG-138 part, DG-168 test, DG-172 part, DG-173, DG-174 |
| R12-A | Files import picker UI test, Music UI tests | (released) | app-r12 (Sonnet) | verified: b2154da; MusicUITests 13 of 13 and three falsifications by main | DG-105, DG-130, DG-50 part |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
