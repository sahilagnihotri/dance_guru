---
name: xcodegen-sandbox
description: "xcodegen cannot run inside the Claude Code sandbox; the project must be generated from Sahil's terminal"
metadata:
  node_type: memory
  type: project
  originSessionId: 2be8c606-9d9b-4a28-8755-71ea01fdd644
  modified: 2026-11-30T04:10:37.825Z
---

`xcodegen generate` fails in the sandbox with NSCocoaErrorDomain 513 on `/var/folders/3b/.../T/<uuid>`. Foundation's
atomic save uses the volume's temporary folder and ignores `TMPDIR`. Setting `TMPDIR` to a repo folder did not help
(tested 2026-11-30). `xcodegen` is not in `sandbox.excludedCommands`; `xcodebuild *` is.

**Why:** the generated DanceGuru.xcodeproj is untracked (project.yml is the source), so every project.yml change needs
a regeneration outside the sandbox.

**How to apply:** after editing project.yml, ask Sahil to run `! scripts/dev/gen-project.sh` (tracked as DG-14), or
to add `xcodegen *` to the excluded commands. Never route generation through an excluded script path to dodge the
sandbox. Related: [[apple-signing]].

Once the project exists, bare `xcodebuild ... test -destination id=<sim udid>` runs unit and UI tests on a simulator
from the session (verified 2026-11-30, iPhone 17 iOS 26.5), and bare `xcrun simctl list` works. `xcrun xcresulttool`
does NOT (same /var/folders T error), so read test counts by running `xcodebuild test` without `-quiet`.

`swift test` run from inside a script or a `$(...)` substitution runs sandboxed and dies with `sandbox_apply:
Operation not permitted` before any test runs (seen 2026-11-30). A mutation loop that greps that output reports every
mutation as surviving, a false all clear. Apply each mutation with a helper script, then run `swift test` bare as its
own call.
