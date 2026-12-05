---
name: followups-workflow-2026-12-04
description: "Movement rounds 1 to 11 closed (round 11 on 2026-12-05 at e9968cc), five step ships, nothing dispatched, next free ID DG-164"
metadata:
  node_type: memory
  type: project
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-04T23:30:00.000Z
---

Round 11 closed on 2026-12-05 at e9968cc: Sahil ruled DG-160 yes (advanced may ship in release 1 once it passes every suite); the five step ships as ballroom advanced; kit 273 of 273, 0 skipped, 109 known; app 280, PracticeUITests 3 of 3 (main ran it with a bare xcodebuild on a clean export plus the copied DanceGuru.xcodeproj; ui-test.sh cannot create a simulator in the sandbox). DG-138 holds 97 rows. Next free ID DG-164. Nothing is dispatched.

Round 10 closed on 2026-12-05 at 8c91fbc (tracking committed after it): four Agent workers, main gate kit 270 of 270, 0 skipped, 128 known issues, one falsification per worker by main. Closed DG-119, 139, 157, 158, 159. Partly: DG-41 (tango pin), DG-138 (15 cleared; rest needs solver collect, pivot, then step out timing, or rulings), DG-123 (five step unbundled behind --advanced), DG-161. New: DG-160 (Sahil: may advanced content ship in release 1), DG-161, DG-162 (rerun app suite). Next free ID DG-163. Nothing is dispatched.

Earlier: round 9 closed at 1978a8b (kit 262, 143 known). Rounds 1 to 3 80aa4b7, 4 and 5 f1d1719, 6 9c7760d, 7 3965dfc, 8 298d411.

Next round candidates: the solver's collect, pivot, then step out timing (DG-138 marks, short crosses, pivots), DG-41 tango hook, DG-161 redesign, DG-162 app rerun, DG-117 2 cm target, DG-120.

Still Sahil's: DG-133 CloudKit deploy (checklist in agent-notes/app-r9.md), DG-22 TestFlight, device checks DG-18 to 21, 23, 47, 51 to 53, 104, 105, 130, 134, and on screen looks DG-154 (with the hipDrop 0.05 tilt), DG-77, DG-142. Rulings by research: [[rulings-by-research]].

**Why:** Sahil said the weekly limits were renewed and to use more agents for speed.

**How to apply:** for each returned round:
- read the worker reports or the journal;
- run the gates on a clean export and falsify one item per worker;
- update Fixed.md, TODO.md and tasks.md;
- commit and push.
