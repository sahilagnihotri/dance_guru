# tasks.md: dispatch state

Last Updated: 2026-12-05

## CURRENT

| ID | Goal | Owned paths | Owner | Status | Closes |
|----|------|-------------|-------|--------|--------|
| R10-1 | solver-r10: DG-41 soft min on pelvis height, DG-159 skip guard test, then DG-138 cross routes figure by figure | `Motion/CouplePoseSolver.swift`, `Tests/.../Motion/CouplePoseSolverTests.swift`, `Tests/.../Motion/OwnFeetClearanceTests.swift`, `agent-notes/solver-r10.md` | agent solver-r10 | awaiting-verification: 53022a1 DG-41, 37a83fd DG-159, a93f790 and 092c0cd DG-157 solver jumps, ff76875 DG-138 plan; OwnFeetClearanceTests handed to content-r10 | DG-41, DG-159, DG-157 (part), DG-138 (part) |
| R10-2 | path-r10: DG-139 foot rests at the collect point, DG-157 foot speed jump | `Motion/FootPath.swift`, its tests, `FeetMotionTests.freeFootPassesTheCollectPointAtSpeed` only, `agent-notes/path-r10.md` | agent path-r10 | 569c516, 7e498f5, c902acd verified (main falsified restFloor 0); now DG-161, also owns `Motion/CouplePoseSolver.swift` and its tests since solver-r10 finished | DG-139, DG-157 |
| R10-3 | motion-r10: DG-119 two sided torso timing curve, DG-158 toe limit test | `Motion/BodyPath.swift`, `Motion/PoseDetail.swift`, `Tests/.../Motion/TorsoTurnTimingTests.swift`, `Tests/.../Motion/FootAngleTests.swift`, `agent-notes/motion-r10.md` | agent motion-r10 | in-progress | DG-119, DG-158 |
| R10-4 | content-r10: DG-123 five step and closed promenade | `scripts/content/author_steps_ballroom.py`, generated ballroom step JSON, sequence rules, `agent-notes/content-r10.md` | agent content-r10 | in-progress: DG-138 routes (8433f6e, beb4628, 6869892 landed; owns OwnFeetClearanceTests), now the remaining cross-room movements then the marks class | DG-123 (part), DG-138 (part) |
| P1-B | Phase B app (plan tasks 8 to 16) | `App/`, `project.yml` | main session | in-progress: tasks 8 and 9 code committed; iOS build and simulator tests green; tasks 10 to 16 code done and simulator verified; TestFlight upload waits on Sahil (DG-22); task 9 checkpoint (DG-15) still open, now with human figures (DG-26 done 9770c76) | DG-2, DG-15, DG-16, DG-18, DG-19, DG-20, DG-21, DG-22 |

App unit runs: take the slot first (`scripts/dev/test-slot.sh acquire <label>`, bare xcodebuild, then `release`), DG-93. UI tests: workers do not run them; one agent runs every UI suite alone at the end.

Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Follow ups: `documentation/plans/2026-12-04-ballroom-followups-and-movement.md` (rounds 1 to 3 closed, paths under `Packages/DanceGuruKit/Sources/DanceGuruKit/`). Kit runs use their own build folder: `swift test --package-path Packages/DanceGuruKit --scratch-path DerivedData/spm-<label>`.
