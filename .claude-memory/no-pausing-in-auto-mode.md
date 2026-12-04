---
name: no-pausing-in-auto-mode
description: In auto mode Sahil wants work to run straight through the plan; never end a turn after a finished task just to report
metadata:
  node_type: memory
  type: feedback
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-11-30T15:48:52.436Z
---

Do not end a turn after finishing a plan task to report and wait. Go straight on to the next task in the plan.
Open questions for Sahil (checkpoints like DG-15) are footnotes, not stopping points.

**Why:** on 2026-11-30 the session stopped after plan task 10 with "next is task 11" and Sahil asked "why were you
waiting?" and "you dont need to wait ...since you are in automode".

**How to apply:** after each commit and push, start the next task in the same turn. Stop only for something that
truly blocks, such as a command only Sahil can run (see [[xcodegen-sandbox]]), or when the plan is finished.
