# Handover: round 15 (closed 2026-12-08)

Say "read HANDOVER.md and continue" in a new session. Read this file, then TODO.md (top section) and tasks.md. Nothing is running.

## Where things stand

- Round 15 is closed. Final gates on 4ae1715 are recorded in Fixed.md ("2026-12-08 (round 15)") and TODO.md.
- Own feet rows held (OwnFeetClearanceTests.throughToday) went from 53 to 41 this round. Known issues 110 to 61.
- Heels stay off by default. What unblocks them is the "DG-69 what unblocks heels" line in TODO.md.
- Next free ID: DG-191.

## Done this round (gated by the worker on a clean export, then by main on 5b0ed22 and 4ae1715)

- DG-179 open embrace overlaps: 4f1b5b3 (sacada m2, sanguchito m3).
- DG-181 media luna: 581ecfb (her step through the collect point; CouplePoseSolver.restedPivot).
- DG-184 open reverse turn: 873c3e9 (T8 walk, besideRouteBeyond 0.03, exempt at 0.0660).
- DG-187 sanguchito exit: acf55db (her sandwich of his foot, pasada with a 0.05 bow).
- DG-185 ocho family: f47e9c3 parada F4, b0c0eba sacada F1, 4ae1715 parada F0 and F1 (back, then forward into the parada; 5 user texts changed).
- DG-69 heels: 412e828 heel tests on an explicit bare rig, ee4d788 Argentine spacing (basic8, salida, baldosas, cortado; cortado pin gone), 9782da9 giros (GIRO_OPEN 0.04; giro pins gone), bb34970 five.step F1, 50bc043 media luna F5, 747045f sacada F5 and parada F4 shod.

## Held, with numbers in TODO.md

- DG-69 heels: ORT legs shod 0.0567; the 5 ballroom follower levels shod (a size needs Annoni 2014's full text, a library copy); cortado F0 shod (needs a free foot heading rule that leaves vals.turn alone).
- DG-184: promenade L0, L1, F0, F1 (the link stays short, DG-188 source verified; DG-190 forward cross route rejected); back.corte L2 and side.step L3.
- DG-185: parada m1 heading, sacada F5's 131.5 exit, sacada F0 and sanguchito F0; a true back-ocho parada is blocked in FootPath.
- DG-189: sanguchito m0 chest overlap in the close hold, no sourced lever.
- DG-182 cruzada entry: Sahil or a teacher.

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
6. Next work, if Sahil wants more: final summaries at the end of agent-notes/luna-r15.md, ballroom-r15.md, sacada-r15.md and heels-r15.md list the leads. Each needs a source before an edit.

## Rules that bite here

- Master only, no branches or worktrees. Pathspec commits. Never `git add -A`, never `--no-verify`.
- No Claude or AI mentions and no Co-Authored-By lines in commits, code or docs. No dashes as dashes in prose.
- Run swift test, xcodebuild, push and fetch bare: no pipes, chains or env prefixes. A push in a chain fails with "Host key verification failed".
- Commit TODO.md, Fixed.md and tasks.md every turn. Every deferral gets a TODO ID and DEFER(DG-xxx).
- Never fit a test threshold to the rows it must pass. The partner legs floor (0.06) is hard. A figure between 0.06 and 0.072 lands only with a pinned DG-143 exemption at its measured value.
- One owner per file at a time. When several workers need author_steps.py, main sets the order.
- Never apply an edit a worker was denied; ask Sahil.
- A patch made before a sibling's landing can revert it: rebuild patches on the new HEAD and check the export's changed file list before committing.
- Messages to a busy worker cross: when a worker repeats a question, resend the ruling with its subject in the summary.

## Still Sahil's

DG-133 CloudKit deploy, DG-22 TestFlight, device checks, DG-182 cruzada lift, on screen looks (DG-154: the
skirt waist ledge, slit flaps and the knee shadow from DG-180; renders in DerivedData/body-r14-renders),
DG-77, DG-142, DG-3 recordings. New this round: a library copy of Annoni et al. 2014 (doi 10.1007/s11332-014-0191-z) for the heels level pins, and a look at the parada's changed cues and teaching notes (4ae1715).
