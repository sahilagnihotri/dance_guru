# TODO

Last Updated: 2026-11-30
Live version: none (nothing built yet)

## 2026-11-30: project 1 core in progress

- Design approved. Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Dispatch state in `tasks.md`.
- Done in DanceGuruKit: plan tasks 1 to 6.
- Milonga meter changed to 2 beats per count (one 2/4 bar), commit 2ad6525. The old 1 beat count filled only half a phrase; the old meter test encoded that bug. See DG-5.
- Plan tasks 5 and 6 done: pose solver 423fd30, playback clock c161673, steps end in their start shape 8c59a35. 71 DanceGuruKit tests green, 0 skipped, each falsified.
- Task 10 code done, simulator run owed (DG-17): LearnSession cc07d4c, layouts 3e57d8d, torso arrow, axis and mirroring c42b7f8 (14 mutations caught), Learn screen with count bar, footprint map, cue, review badge and controls. The task 9 preview screen is gone; Learn > a step now opens the Learn screen. 38 app unit tests green on the macOS app-check, 0 skipped.
- Phase B started. Signing: team 5W67TF3579 (Agnihotri AS), read from Xcode. Bundle id `se.agnihotri.danceguru`, container `iCloud.se.agnihotri.danceguru`, following SleepScope's `se.agnihotri` prefix; cheap to change until the id is registered. Store package DanceGuruStore done (fe0bca6, 8 tests, falsified). App shell sources (3d2d710) compile on macOS and their 2 unit tests pass, falsified, through `scripts/dev/app-check.sh`; iOS build and simulator tests now done (see Fixed.md).
- Plan task 9 code done: RealityKit couple view, Learn step list, looping preview at 50% speed (7e1d49c). 12 app unit tests, each falsified. One mutation showed a dead branch in the bone code, now removed. Tasks 10 to 15 wait for the checkpoint: Sahil watches the basic 8 (Learn > Basic 8) and agrees it reads as tango (DG-15).
- Plan task 7 (rhythms, beat tracker) is verified done: 32 tests green in debug and release, rerun by the main session with one spot falsification. See Fixed.md.
- Running tests inside the Claude Code sandbox: only the bare `swift test --package-path Packages/<name>` works. `scripts/dev/test.sh` hits "Operation not permitted" on `.build` there, so it is for a normal terminal.
- Backend decided: CloudKit (Sahil's call).

## P1: Project 1, Tango basics

- [ ] DG-17 Sahil: run `! scripts/dev/gen-project.sh` once. The checked-out DanceGuru.xcodeproj predates the synced folders in project.yml (no `PBXFileSystemSynchronizedRootGroup`), so the iOS build still asks for the deleted CouplePreview.swift and cannot see the Learn screen files. After that, run and falsify `LearnScreenUITests` on the iPhone 17 simulator (role switch keeps the count and changes the cue, review badge, footprints toggle).
- [ ] DG-16 Check CloudKit sync with a signed in iCloud account (simulator or device): change a setting on one, see it on the other. The simulator test runs had no account: the log shows `CKAccountStatusNoAccount`, mirroring setup failed, and the app kept working on the same store. Whether it starts syncing after sign in is unverified.
- [ ] DG-15 Task 9 checkpoint: run the app (Xcode, iPhone 17 simulator), open Learn > the basic 8, try all four cameras, and say whether it reads as tango. If not, revisit the pose solver before Tasks 10 to 15.
- [ ] DG-2 Spike: two figures doing the basic 8 from a hand-written step JSON (biggest technical unknown).
- [ ] DG-3 Build an annotated test set of tango, milonga and vals recordings for beat tracker accuracy.
- [ ] DG-4 Find a qualified tango teacher to review all authored step content before release. Specific question for the basic 8: it is authored with the leader walking in line with the follower on counts 3, 4 and 6, not outside partner. Confirm or correct the foot positions.

- [ ] DG-5 Confirm with Sahil and the teacher how a milonga "count" is spoken in class. The app now assumes one count per 2/4 bar (2 beats), so walking on every beat is quick steps of half a count. Cheap to reverse: `Style.swift` meter plus `milonga.pause` in `author_steps.py`. The Learn count bar also labels a 1 beat milonga step S and a half beat step Q (`CountBarLayout.slowBeats`), so traspie reads Q Q S; change it with the meter.

- [ ] DG-6 App rule from the beat tracker: pause the figures on `confidence` dropping, never on beat count. When music stops the tracker can place one tentative beat after the last onset (`agent-notes/audio.md`). Pin it in the plan task that wires the tracker to playback.
- [ ] DG-7 Tune the tracker's downbeat templates on real recordings once DG-3 exists. The synth uses tango beat 3 at 0.75 of beat 1 and milonga beat 2 at 0.6, a deviation from the plan's "accented 1 and 3" so the downbeat can be decided at all.

## P2: Later projects (each needs its own design doc)

- [ ] DG-10 Project 2: camera instructor. Verify how well Apple Vision tracks two people in a close embrace.
- [ ] DG-11 Project 3: event calendar. `oslo.tango.no` returned HTTP 502 on 2026-11-30 and `tango.no` is a shop, so a reliable event source is still needed. Facebook events have no public API.
- [ ] DG-13 Watch companion, after project 1 ships. Wrist haptic on each beat, driven by the phone's tracked tempo and phase, with the watch running its own clock. Apple Watch first (same Swift code). Garmin Connect IQ (Monkey C) is possible but its haptic timing and phone link latency are unverified.
- [ ] DG-12 Project 4: partner finding and community on the CloudKit public database, with report, block, content filter, 18+.
