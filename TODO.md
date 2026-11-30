# TODO

Last Updated: 2026-11-30
Live version: none (nothing built yet)

## 2026-11-30: project 1 core in progress

- Design approved. Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Dispatch state in `tasks.md`.
- Done in DanceGuruKit: plan tasks 1 to 6.
- Milonga meter changed to 2 beats per count (one 2/4 bar), commit 2ad6525. The old 1 beat count filled only half a phrase; the old meter test encoded that bug. See DG-5.
- Plan tasks 5 and 6 done: pose solver 423fd30, playback clock c161673, steps end in their start shape 8c59a35. 71 DanceGuruKit tests green, 0 skipped, each falsified.
- Plan tasks 10 to 14 done. Task 14: hidden annotate tool (Settings, tap the version 7 times): play a recording from Files, tap beats, hold for downbeats, double tap for phrase starts, export `<name>.beats.json`, and score the tracker against a folder of annotations (beat and downbeat F). Unit tests falsified 8 ways, UI test 2 ways. Full simulator run green (68 unit, 5 UI).
- Plan task 15 done: Learn > "On the floor" opens floor mode. Tap the detected floor where you will stand, facing the way you will dance; your role's prints appear life size, the foot landing now lit and the next one half lit, counts and cue on top. Placement and lighting logic in `FloorGuide` (6 unit tests, falsified 6 ways); the simulator fallback and Done covered by a UI test (falsified 2 ways). Full run green (74 unit, 6 UI). The AR itself is DG-21. Next: plan task 16, end to end UI test and TestFlight.
- Phase B started. Signing: team 5W67TF3579 (Agnihotri AS), read from Xcode. Bundle id `se.agnihotri.danceguru`, container `iCloud.se.agnihotri.danceguru`, following SleepScope's `se.agnihotri` prefix; cheap to change until the id is registered. Store package DanceGuruStore done (fe0bca6, 8 tests, falsified). App shell sources (3d2d710) compile on macOS and their 2 unit tests pass, falsified, through `scripts/dev/app-check.sh`; iOS build and simulator tests now done (see Fixed.md).
- Plan task 9 code done: RealityKit couple view, Learn step list, looping preview at 50% speed (7e1d49c). 12 app unit tests, each falsified. One mutation showed a dead branch in the bone code, now removed. Tasks 10 to 15 wait for the checkpoint: Sahil watches the basic 8 (Learn > Basic 8) and agrees it reads as tango (DG-15).
- Plan task 7 (rhythms, beat tracker) is verified done: 32 tests green in debug and release, rerun by the main session with one spot falsification. See Fixed.md.
- Running tests inside the Claude Code sandbox: only the bare `swift test --package-path Packages/<name>` works. `scripts/dev/test.sh` hits "Operation not permitted" on `.build` there, so it is for a normal terminal.
- Backend decided: CloudKit (Sahil's call).

## P1: Project 1, Tango basics

- [ ] DG-21 On a real iPhone: Learn > Basic 8 > On the floor. Allow the camera, point at the floor until the coaching overlay finishes, tap where you will stand. Check the prints sit flat on the floor at life size (about 22 cm long), that forward points the way the phone looked, that left prints are blue and right orange, that the lit print follows the counts, and that Done returns to the step with the camera off. Not testable in the simulator (no world tracking); only the fallback screen is UI tested. Things to judge there: prints are boxes, not foot shapes; the step does not re-anchor if tracking drifts; the counts start only after the tap, so check they do not jump.
- [ ] DG-20 On a real iPhone: Practice > built-in rhythm > Record, accept ReplayKit's consent sheet, record 20 s, stop. Check the Library video shows the figures, has the rhythm audible (app audio track) and, on the mic, the room audio (mic track); check the two audio tracks play together in Photos after Save to Photos (add-only prompt) and after sharing. Not testable in the simulator: UI tests swap in SyntheticRecorder. Risks to judge there: the AAC writer is set to 44.1 kHz mono while the mic may deliver 48 kHz; ReplayKit's mic capture alongside the MicListener's AVAudioEngine tap.
- [ ] DG-19 On a real iPhone with tango playing from a speaker: Practice > Listen to music should lock within a few seconds and the figures should start on a bar line; tap along at half speed and check the tempo follows the taps; stop the music and check the figures pause. Not testable in the simulator. Known gaps to judge there: (a) the figures start on the next DOWNBEAT, not the next phrase start as the plan says, because the tracker does not find phrases yet; (b) mic input latency is not subtracted, so the figures may trail the music by about 10 to 20 ms; (c) the built-in rhythm's beat ignores output latency, larger on Bluetooth speakers.
- [ ] DG-18 On a real iPhone, Learn > Basic 8 at 100%: check the spoken count lands on the beat (not late) and the taps fire on counts 1 and 3 of each bar. The simulator has no haptics and its speech latency is not a phone's. If speech is late, the smoothing in `CountingAids.recordStart` is where to look.
- [ ] DG-16 Check CloudKit sync with a signed in iCloud account (simulator or device): change a setting on one, see it on the other. The simulator test runs had no account: the log shows `CKAccountStatusNoAccount`, mirroring setup failed, and the app kept working on the same store. Whether it starts syncing after sign in is unverified.
- [ ] DG-15 Task 9 checkpoint: run the app (Xcode, iPhone 17 simulator), open Learn > the basic 8, try all four cameras, and say whether it reads as tango. If not, revisit the pose solver before Tasks 10 to 15.
- [ ] DG-2 Spike: two figures doing the basic 8 from a hand-written step JSON (biggest technical unknown).
- [ ] DG-3 Build an annotated test set of tango, milonga and vals recordings for beat tracker accuracy. The tool exists now (Settings, version x7). Sahil picks the recordings (licensing is his call), annotates each on a device, keeps audio and `.beats.json` side by side in one Files folder, and runs Evaluate on it. Not yet exercised on a device: the Files pickers, playback, the Share sheet and real touch timing (simulator UI test only covers the 7-tap gate and one pad tap).
- [ ] DG-4 Find a qualified tango teacher to review all authored step content before release. Specific question for the basic 8: it is authored with the leader walking in line with the follower on counts 3, 4 and 6, not outside partner. Confirm or correct the foot positions.

- [ ] DG-5 Confirm with Sahil and the teacher how a milonga "count" is spoken in class. The app now assumes one count per 2/4 bar (2 beats), so walking on every beat is quick steps of half a count. Cheap to reverse: `Style.swift` meter plus `milonga.pause` in `author_steps.py`. The Learn count bar also labels a 1 beat milonga step S and a half beat step Q (`CountBarLayout.slowBeats`), so traspie reads Q Q S; change it with the meter.

- [ ] DG-7 Tune the tracker's downbeat templates on real recordings once DG-3 exists. The synth uses tango beat 3 at 0.75 of beat 1 and milonga beat 2 at 0.6, a deviation from the plan's "accented 1 and 3" so the downbeat can be decided at all.

## P2: Later projects (each needs its own design doc)

- [ ] DG-10 Project 2: camera instructor. Verify how well Apple Vision tracks two people in a close embrace.
- [ ] DG-11 Project 3: event calendar. `oslo.tango.no` returned HTTP 502 on 2026-11-30 and `tango.no` is a shop, so a reliable event source is still needed. Facebook events have no public API.
- [ ] DG-13 Watch companion, after project 1 ships. Wrist haptic on each beat, driven by the phone's tracked tempo and phase, with the watch running its own clock. Apple Watch first (same Swift code). Garmin Connect IQ (Monkey C) is possible but its haptic timing and phone link latency are unverified.
- [ ] DG-12 Project 4: partner finding and community on the CloudKit public database, with report, block, content filter, 18+.
