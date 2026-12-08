# Handover: round 14 (closed 2026-12-08)

Say "read HANDOVER.md and continue" in a new session. Read this file, then TODO.md (top section) and tasks.md. Nothing is running.

## Where things stand

- Round 14 is closed. The final gate on dcdbd73 is recorded in Fixed.md ("2026-12-08 (round 14)").
- Own feet rows held (OwnFeetClearanceTests.throughToday) went from 73 to 53 this round.
- Rulings live in agent-notes/research-r14.md:
  - T1 to T18, from the first research sweep;
  - U1 to U5, from the leads research (wf_9b9e0bf7-086,
    documentation/research/2026-12-08-round14-leads-research.json).
- Next free ID: DG-188.

## Done this round (each gated by main on a clean HEAD export)

- c7790ea DG-154 skirt cloth no longer stretches.
- Solver (solver-r14):
  - d6039f5: the own feet check now measures floor slides;
  - 7014303: T6, in-line marks count on the moving foot's own side;
  - 2a964cc: T7, floor heel route for back crosses (73 to 70);
  - 076955a.
- 9a96831 T4 chest to pelvis clamp (Dissociation.swift).
- DG-179 open embrace:
  - body: 18eb961 T15 arms, 2451f51 T14 upright lean, 3133dd8 and 70003da tests;
  - content: b74a1c6. The open figures stand 0.48 apart, the sanguchito 0.44, and the cortado is close with her chest at 165.
- DG-180 shin tab: eba8a90.
- DG-181 giro family:
  - 28a5d46 giro.right;
  - f18e1b3: her chest square in giro.right (chest_from_pelvis 90), replacing a7c45c1's hand slide, which closes DG-183;
  - bd49b7e giro.left: his free foot collected behind, her pelvis 42.5 toward him at F1;
  - ddd8ad2 vals.turn: collected pivot;
  - dcdbd73: the cap only on giro.right, with the giroFamily list.
  - media.luna stays held.
- DG-138:
  - T5: a1d90f5 sanguchito, 4b4f187 sacada F5;
  - T10: 63a027f, sanguchito feet apart;
  - T11: 3c92cc5, his feet beside each other.
- DG-186 app test fix: 3621c00.

## Held, with numbers in TODO.md

- DG-181 media.luna: his standing left shin is 0.0129 from her left shin at beat 2.55, wherever his free foot goes.
- DG-182 cruzada entry: needs Sahil or a teacher. The sourced shape lifts her ball up to about 3.5 cm over the standing forefoot, and no source gives a height.
- DG-184 ballroom in-line marks: shins 0.034 to 0.041, under the hard 0.06.
- DG-185 ocho family steps that can't run straight under T4. The sacada F5 exit pivot is 131.5 against the sourced 90.
- DG-187 sanguchito leader 4 and follower 6. Leader 2 clears by only 0.002.
- DG-179 leftovers: two chest overlap moments (sacada m2, sanguchito m3).
- DG-69 heels: the T16 shod rerun still fails the giros, cortado legs and four own feet rows.

## Resume recipe

1. Run `git status`, which should be clean. `uptime` should be under 40 before any heavy run.
2. Kit:
   - `scripts/dev/kit-slot.sh acquire <label>` (2 slots);
   - export HEAD into `DerivedData/<label>` with `git archive HEAD | tar -x -C DerivedData/<label>`;
   - run bare: `swift test --package-path DerivedData/<label>/Packages/DanceGuruKit --scratch-path DerivedData/spm-main-r10 --xunit-output DerivedData/<x>.xml --quiet`;
   - `release`.
   Counts come from the "Test run with" line and `DerivedData/<x>-swift-testing.xml` (grep `<skipped`).
3. Patching inside DerivedData: use `patch -p1`. `git apply` silently skips every path there, because DerivedData sits inside the repo.
4. App unit suite:
   - `scripts/dev/test-slot.sh acquire main-app`;
   - export plus a copy of `DerivedData/main-r12ui/DanceGuru.xcodeproj`;
   - run bare: `xcodebuild test -project DerivedData/<x>/DanceGuru.xcodeproj -scheme DanceGuru -destination id=6B07DD33-C2C8-4E93-8A9A-7C54839A8911 -derivedDataPath DerivedData/xcb-main-bis -only-testing:DanceGuruTests -quiet`.
   - UI suites run alone with `-only-testing:DanceGuruUITests`.
   - `-only-testing` with a test function name runs 0 tests, so filter by suite.
   - App counts without xcresulttool, which can't run in the sandbox:
     ```
     cd DerivedData/xcb-<label>/Logs/Test && R=$(ls -td *.xcresult | head -1) && cd "$R/Data" && for f in data.*; do (zstd -dc "$f" 2>/dev/null || cat "$f") | grep -a -o "testsCount[^,]\{0,24\}\|SOME-PRINT-TAG[^\"]\{0,300\}"; done | sort -u
     ```
     `testsCount[S3:IntK2:_vV3:329]` means 329 tests. This gives the total only. Failures come from the
     "Failing tests:" list and the exit code.
5. Step content is generated: run `python3 scripts/content/author_steps.py Packages/DanceGuruKit/Sources/DanceGuruKit/Resources/steps` without `-I`. author_steps_sacada.py and author_steps_ballroom.py work the same way.
6. Next work, if Sahil wants more: design leads are at the end of agent-notes/giro-r14.md, solver-r14.md (DG-184) and content2-r14.md. Each needs a source before an edit.

## Rules that bite here

- Master only, no branches or worktrees. Pathspec commits. Never `git add -A`, never `--no-verify`.
- No Claude or AI mentions and no Co-Authored-By lines in commits, code or docs. No dashes as dashes in prose.
- Run swift test, xcodebuild, push and fetch bare: no pipes, chains or env prefixes. A push in a chain fails with "Host key verification failed".
- Commit TODO.md, Fixed.md and tasks.md every turn. Every deferral gets a TODO ID and DEFER(DG-xxx).
- Never fit a test threshold to the rows it must pass. The partner legs floor (0.06) is hard. A figure between 0.06 and 0.072 lands only with a pinned DG-143 exemption at its measured value.
- One owner per file at a time. When several workers need author_steps.py, main sets the order.
- Never apply an edit a worker was denied; ask Sahil.

## Still Sahil's

DG-133 CloudKit deploy, DG-22 TestFlight, device checks, DG-182 cruzada lift, on screen looks (DG-154: the
skirt waist ledge, slit flaps and the knee shadow from DG-180; renders in DerivedData/body-r14-renders),
DG-77, DG-142, DG-3 recordings.
