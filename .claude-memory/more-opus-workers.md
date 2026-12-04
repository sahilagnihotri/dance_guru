---
name: more-opus-workers
description: In dance_guru Sahil wants more Opus workers than the default 2 Opus cap and faster turnaround
metadata:
  node_type: memory
  type: feedback
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-12-02T22:55:14.502Z
---

On 2026-12-02 Sahil said "use more opus agents ... we have limit to kill" and "do work faster". The global default (2 Opus plus 4 Sonnet) is raised for this project: use Opus for most workers, up to about 4 Opus at once, and move on without waiting between rounds.

**Why:** spend headroom is available and speed matters more than economy right now.
**How to apply:** default workflow agents to Opus; still one owned file area per worker and pathspec commits; keep the machine budget for heavy builds. Related: [[no-pausing-in-auto-mode]].
