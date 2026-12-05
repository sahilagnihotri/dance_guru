---
name: followups-workflow-2026-12-04
description: "Movement rounds 1 to 12 closed (round 12 on 2026-12-05 at 37ec6b4), nothing running, next free ID DG-178"
metadata:
  node_type: memory
  type: project
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-05T18:00:00.000Z
---

Round 12 closed on 2026-12-05 (Sahil: "finish all remaining issues that are left"). Five Agent workers (solver-r12, path-r12, body-r12, content-r12, app-r12), all released. Main gate on b09e3fd: kit 306 of 306, 0 skipped, 92 known; app unit suite and all ten UI suites passed (exit 0). Next free ID DG-178. Nothing is dispatched.

Handovers for next round live in agent-notes/: body-r12.md (DG-175 order: content brings partners nearer in tango.parada and ochos.forward, then switch HumanRetarget.shoulders to the skeleton with the approved lean test rewrite), content-r12.md (outside swivel bundling rows; m7 and m8 go in as known issues under DG-163), solver-r12.md (DG-138 routes all rejected).

Round 12 rulings by main: partner legs 0.06 floor stands; no brush exemption for crosses; DG-117 level pins may not rise; never fit test thresholds to the rows they must pass; the 0.06 joined hold floor stays; heels (DG-69) stay off screen until level and legs hold in heels.

Machine lesson: load average reached 170 on 18 cores with four workers each running swift test, and the simulator then refused launches as "Busy"; cap workers to one heavy run each and check uptime before app runs.

Earlier: round 11 e9968cc (kit 273, 109 known), round 10 8c91fbc, round 9 1978a8b, rounds 1 to 8 as before.

Still Sahil's: DG-133 CloudKit deploy, DG-22 TestFlight, device checks, on screen looks DG-154 (now with the skirt and its dent where his leg presses), DG-77, DG-142, teacher questions (DG-4), DG-3 recordings. Rulings by research: [[rulings-by-research]].

**Why:** Sahil wants every code closable item closed with parallel workers and evidence.

**How to apply:** for each returned item: gate on a clean export, falsify, update Fixed.md, TODO.md and tasks.md, commit and push.
