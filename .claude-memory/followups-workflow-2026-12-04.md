---
name: followups-workflow-2026-12-04
description: "2026-12-04 movement rounds 1 to 9 closed (1978a8b), next free ID DG-162, round 10 running"
metadata:
  node_type: memory
  type: project
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-04T23:30:00.000Z
---

Round 9 closed at 1978a8b. On 2026-12-05 round 10 was dispatched as four Agent workers (tasks.md R10-1 to R10-4: solver-r10, path-r10, motion-r10, content-r10). The next free TODO ID is DG-162 (DG-160 advanced release scope, DG-161 gentler hairpin stop).

Last gates (round 9): kit 262 of 262 with 0 skipped and 143 known issues, Store 18, Audio 69, app 278 on My Mac, ui-test.sh 30. Main falsified DG-121. Earlier closes: rounds 1 to 3 80aa4b7, 4 and 5 f1d1719, 6 9c7760d, 7 3965dfc, 8 298d411, DG-155 16cbf0d.

Round 10 queue (doable without a ruling, see TODO.md for detail): DG-41 soft min in CouplePoseSolver.solved, DG-139 reversal at the collect point (51 movements), DG-157 foot speed jump, DG-158 FootAngleTests limit, DG-159 move aside skip guard, DG-119 two sided torso curve (zeroed tangents give 11 of 78), DG-138 beside then across routes per figure (133 held), DG-123 five step and closed promenade. Research for rulings is in agent-notes/research-*.md, see [[rulings-by-research]].

Still Sahil's: DG-133 CloudKit deploy (checklist in agent-notes/app-r9.md), DG-22 TestFlight, device checks DG-18 to 21, 23, 47, 51 to 53, 104, 105, 130, 134, and on screen looks DG-154, DG-77, DG-142.

**Why:** Sahil said the weekly limits were renewed and to use more agents for speed.

**How to apply:** for each returned round:
- read the .result or the journal;
- run the gates on a clean export and falsify one item;
- update Fixed.md, TODO.md and tasks.md;
- commit and push.
