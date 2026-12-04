---
name: at-usage-limit-2026-12-04
description: "Usage limit episode on 2026-12-04: Sahil said at limit about 04:00, renewed by 15:25; how to wind down next time"
metadata:
  node_type: memory
  type: feedback
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-04T14:25:21.396Z
---

On 2026-12-04 at about 04:00, Sahil said "use less agents we are at limit", then "stop at a good time". By 15:25 he said "our limits were renewed", so normal fan-out ([[more-opus-workers]]) applies again.

**Why:** spend limits kill agents with no warning, and uncommitted work is lost.

**How to apply:** when Sahil says near or at the limit, launch no workflows, finish and push what is open, and stop. Resume normal work only when he says the limits are renewed.
