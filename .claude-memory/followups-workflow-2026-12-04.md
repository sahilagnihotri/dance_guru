---
name: followups-workflow-2026-12-04
description: "Round 13 closed 2026-12-08 (4e1a7a1, gate ea9e409), nothing running, next free ID DG-180"
metadata:
  node_type: memory
  type: project
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-07T12:00:00.000Z
---

ROUND 14 RUNNING 2026-12-08 (research rulings T1 to T18 in agent-notes/research-r14.md; workers content-r14, body-r14, giro-r14, solver-r14, clamp-r14, look-r14; state in tasks.md and TODO.md "round 14 running"). ROUND 13 CLOSED 2026-12-08: DG-175, DG-178 closed (38039a3), DG-96 R5 (ea9e409), DG-69 shod body (9dd6b50, d68c5e6), DG-117 knee rejected; gate ea9e409 kit 315 of 315, 0 skipped, 93 known, app 286, UI exit 0; nothing running; next work is a design round (DG-138, DG-179). HANDOVER.md holds the history. Earlier: round 13 opened on 2026-12-07 (Sahil pasted the round 12 leftovers plus "use internet for DG-4 own-foot marks"). Rulings R1 to R9 with sources in agent-notes/research-r13.md; per-item state in TODO.md "2026-12-07: round 13 running" and tasks.md (R13-S, R13-C released, R13-B). Pushed to a3b28a1. Last full gate: ca5ce1a kit 307 of 307, 0 skipped, 93 known. Ungated: body-r13 commits cb5852a (skirt), 0cc4b4d. body-r13 had UNCOMMITTED edits in HumanRetarget.swift, HumanRig.swift, SequenceEmbrace.swift, HumanRigTests.swift, OutsideReverseTurnHoldTests.swift, CoupleView.swift (the DG-175 real shoulders switch plus DG-178 joinedHands push); its queue after that: R5 (A) for DG-96, R3 knee try, two shod body failures (DerivedData/body-r13-shod.patch), handover in agent-notes/body-r13.md. If DG-178 clears, drop the withKnownIssue in SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide. Then the round close: kit, app unit, UI suites, Fixed.md, push, report. Next free ID DG-180.

Round 12 closed on 2026-12-05 (Sahil: "finish all remaining issues that are left"). Five Agent workers (solver-r12, path-r12, body-r12, content-r12, app-r12), all released. Main gate on b09e3fd: kit 306 of 306, 0 skipped, 92 known; app unit suite and all ten UI suites passed (exit 0). Next free ID DG-178. Nothing is dispatched.

Handovers for next round live in agent-notes/: body-r12.md (DG-175 order: content brings partners nearer in tango.parada and ochos.forward, then switch HumanRetarget.shoulders to the skeleton with the approved lean test rewrite), content-r12.md (outside swivel bundling rows; m7 and m8 go in as known issues under DG-163), solver-r12.md (DG-138 routes all rejected).

Round 12 rulings by main: partner legs 0.06 floor stands; no brush exemption for crosses; DG-117 level pins may not rise; never fit test thresholds to the rows they must pass; the 0.06 joined hold floor stays; heels (DG-69) stay off screen until level and legs hold in heels.

Machine lesson (round 14): six Opus workers drove load to 123; kit runs now go through scripts/dev/kit-slot.sh (2 slots, f3f5ff4), put it in every brief. Earlier machine lesson: load average reached 170 on 18 cores with four workers each running swift test, and the simulator then refused launches as "Busy"; cap workers to one heavy run each and check uptime before app runs.

Earlier: round 11 e9968cc (kit 273, 109 known), round 10 8c91fbc, round 9 1978a8b, rounds 1 to 8 as before.

Still Sahil's: DG-133 CloudKit deploy, DG-22 TestFlight, device checks, on screen looks DG-154 (now with the skirt and its dent where his leg presses), DG-77, DG-142, teacher questions (DG-4), DG-3 recordings. Rulings by research: [[rulings-by-research]].

**Why:** Sahil wants every code closable item closed with parallel workers and evidence.

**How to apply:** for each returned item: gate on a clean export, falsify, update Fixed.md, TODO.md and tasks.md, commit and push.
