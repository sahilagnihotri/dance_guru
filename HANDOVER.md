# Handover: round 13 (closed 2026-12-08)

**Round 13 is closed.** The uncommitted batch landed as 38039a3 and ea9e409, and shod fixes as 9dd6b50 and d68c5e6. Gate on ea9e409: kit 315 of 315, 0 skipped, 93 known; app 286 of 286; UI suites exit 0. Nothing is running and the tree is clean. What is left needs a design round (DG-138 own feet marks, DG-179 open embrace distance, with DG-69 Argentine spacing in heels and DG-96 heights) or Sahil (deploys, device and screen checks). The sections below are the history of how the round resumed.

Say "read HANDOVER.md and continue" in a new session. This file is the starting point. TODO.md, tasks.md and
the agent notes hold the detail.

## Where things stand

- Pushed to origin/master up to the commit that added this file. Last full gate: ca5ce1a, kit 307 of 307,
  0 skipped, 93 known issues.
- **No workers are running.** The session that ran round 13 stopped every background agent.
- What Sahil asked for in round 13: fix the items held in round 12 (heels DG-69, swivel and lady outside turn
  DG-163 and DG-96, rock turn step 5 DG-111, shorter stride DG-117, real shoulders DG-175), source the
  unsourced values (sanguchito angle, swivel step and torso, shoe sole, skirt sizes), and research marks with
  a source for the 73 held own-foot steps (DG-4, DG-138).
- Rulings R1 to R9 with citations: `agent-notes/research-r13.md` (full research in
  `documentation/research/2026-12-07-round13-research.json`). Research stands in for Sahil's and a teacher's
  rulings (memory `rulings-by-research`), never for deploys.

## Done this round (gated by main unless marked)

| Commit | What |
|--------|------|
| 1185dc7 | Sanguchito chest 215 to 220 (225 misses her hand target by 0.019 m against the 1 cm gate) |
| 3360c9f | SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide on the R9 reading; found DG-178 (known issue) |
| ca5ce1a | Swivel OS2 0.08 marked unsourced (R4 does not fix a length) |
| e6280df | Heels kit side: sole 0.003, his heel 2.5 cm, knee bend from Titchenal 2015 |
| 4100e40, 27c181b | OwnFeetClearanceTests on rig.legs; collect gap cites ANSUR II |
| cb5852a | **Not gated yet.** Skirt: hem 0.19 m below the knee, right side seam slit 0.375 m (R8) |
| 0cc4b4d | **Not gated yet.** FootAngleTests on rig.legs |

Held with sourced reasons (recorded in TODO.md under each ID): DG-111 (19 failures, ruled against on
Blackford, Moore, DeChenne), DG-163 swivel (8 failures bundled), DG-138 own feet (no sourced route clears a
row; needs a design round), DG-69 on screen (shod probe: 8 failures, ballroom level rows have no content
route). New: DG-178 (his left wrist inside her chest in the sanguchito, beat 4.97), DG-179 (open embrace
figures danced at close distance, a design round).

## Uncommitted work in the tree (body-r13's, unverified)

Six files, about 274 lines:

- `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/HumanRetarget.swift`: DG-175, `shoulders` returns the
  skeleton's shoulders.
- `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/HumanRig.swift`: DG-178, joinedHands pushed out of the
  chests (was measured at chestDepth exactly 1.0); her hand on his upper arm at 0.15 <= s < 1.
- `Packages/DanceGuruKit/Sources/DanceGuruKit/Motion/SequenceEmbrace.swift`: R5 option (A) for DG-96, her
  chest yaw turned square to his in outside partner.
- `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/HumanRigTests.swift`: lean test rewrite,
  joinedHandsMeetPalmToPalm on the shared R9 reading, two DG-176 fixture rows as known issues.
- `Packages/DanceGuruKit/Tests/DanceGuruKitTests/Motion/OutsideReverseTurnHoldTests.swift`: R5 (A) tests;
  the 7 reach frames and the hand under his shoulder go in as known issues under DEFER(DG-96).
- `App/Sources/Figures/CoupleView.swift`: app side of the above.

All of these changes were approved by main (see `agent-notes/body-r13.md`). Its kit run was cut off by the
stop, so nobody has seen them pass.

## Resume recipe

1. `git status`: the six files above should be the only changes. `uptime` should be under 40 before any
   heavy run.
2. Kit on the tree. Export HEAD plus the diff into `DerivedData/<label>`, then run bare:
   `swift test --package-path DerivedData/<label>/Packages/DanceGuruKit --scratch-path DerivedData/spm-main-r10 --xunit-output DerivedData/<x>.xml --quiet`.
   Counts: `DerivedData/<x>-swift-testing.xml` and the "Test run with" line. Expect 307 or more tests,
   0 failed, 0 skipped.
3. If it is green, split the diff into commits by item (DG-175, DG-178, R5/DG-96), each with its tests, using
   pathspec commits only. Falsify each one: revert the fix, watch its test fail, restore it.
4. If DG-178 now clears, the withKnownIssue DEFER(DG-178) in
   `SacadaFamilyTests.holdSitsBetweenThemOnTheOpenSide` goes unrecorded. Remove it and move DG-178 to
   Fixed.md.
5. App unit suite through the slot: `scripts/dev/test-slot.sh acquire main-app`, export with
   `git archive HEAD | tar -x -C DerivedData/<x>` plus a copy of `DerivedData/main-r12ui/DanceGuru.xcodeproj`,
   then run bare:
   `xcodebuild test -project DerivedData/<x>/DanceGuru.xcodeproj -scheme DanceGuru -destination id=6B07DD33-C2C8-4E93-8A9A-7C54839A8911 -derivedDataPath DerivedData/xcb-main-bis -only-testing:DanceGuruTests -quiet`.
   Release the slot. This also gates cb5852a and 0cc4b4d.
   App counts without xcresulttool. It cannot run in the sandbox because it writes a cache under
   /var/folders. Instead, read the newest bundle's data files directly. They are zstd-compressed and hold
   the test log text, including `print` lines:
   ```
   cd DerivedData/xcb-<label>/Logs/Test && R=$(ls -td *.xcresult | head -1) && cd "$R/Data" && for f in data.*; do (zstd -dc "$f" 2>/dev/null || cat "$f") | grep -a -o "testsCount[^,]\{0,24\}\|SOME-PRINT-TAG[^\"]\{0,300\}"; done | sort -u
   ```
   One record ends in `_vV<n>:<count>`; for example `testsCount[S3:IntK2:_vV3:329]` means 329 tests. The
   other record ends in `:0`. This gives the total only, not pass or skip counts. Failures still come from
   the xcodebuild "Failing tests:" list and its exit code. Print tags from tests (for example
   `SHIN-CAPSULES`) can be read the same way.
6. The rest of body-r13's queue, one commit each (a fresh Opus worker can take it, briefed from
   `agent-notes/body-r13.md`):
   - R3 knee relaxation try for DG-117 (the bob limits stay; record the result either way);
   - the two shod body failures, using the recipe in `DerivedData/body-r13-shod.patch` (the notes give the
     steps);
   - a handover section at the end of `agent-notes/body-r13.md`.
7. Round close: full kit, app unit suite, then every UI suite alone (`-only-testing:DanceGuruUITests`).
   Write the round 13 closed section in Fixed.md, remove closed items from TODO.md, mark the tasks.md rows,
   update the memory note `followups-workflow-2026-12-04`, push, report to Sahil in plain language.

## Rules that bite here

- Master only, no branches or worktrees. Pathspec commits. Never `git add -A`, never `--no-verify`.
- No Claude or AI mentions and no Co-Authored-By lines in commits, code or docs. No dashes as dashes in prose.
- Run swift test, xcodebuild, push and fetch bare: no pipes, chains or env prefixes.
- Commit TODO.md, Fixed.md and tasks.md every turn. Every deferral gets a TODO ID and DEFER(DG-xxx).
- Never fit a test threshold to the rows it must pass. The 0.06 partner leg floor and the bob limits stand.
- Never apply an edit a worker was denied; ask Sahil.
- At most about 4 Opus workers, one heavy run each, wait while load is above 40.
- Next free ID: DG-180.

## Still Sahil's

DG-133 CloudKit deploy, DG-22 TestFlight, device checks, on screen looks (DG-154, now including the skirt
slit's thin light seam line), DG-77, DG-142, DG-3 recordings, and a design round for DG-138 own feet and
DG-179 embrace distance.

- xcodebuild -only-testing with a test function name runs 0 tests in this project; filter by suite (e.g. -only-testing:DanceGuruTests/HumanFigureTests) and read the count with the xcresult recipe above.
