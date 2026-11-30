# TODO

Last Updated: 2026-11-30
Live version: none (nothing built yet)

## 2026-11-30: project 1 core in progress

- Design approved. Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Dispatch state in `tasks.md`.
- Done in DanceGuruKit: plan tasks 1 to 4 (musical time, step model and library, validator, release 1 content, sequence generator), 49 tests green, 0 skipped, each falsified. Generator commit 83abf0c.
- Milonga meter changed to 2 beats per count (one 2/4 bar), commit 2ad6525. The old 1 beat count filled only half a phrase; the old meter test encoded that bug. See DG-5.
- Next in the main session: plan tasks 5 and 6 (pose solver, playback clock). Plan task 7 (rhythms, beat tracker) is verified done: 32 tests green in debug and release, rerun by the main session with one spot falsification. See Fixed.md.
- Running tests inside the Claude Code sandbox: only the bare `swift test --package-path Packages/<name>` works. `scripts/dev/test.sh` hits "Operation not permitted" on `.build` there, so it is for a normal terminal.
- Backend decided: CloudKit (Sahil's call).

## P1: Project 1, Tango basics

- [ ] DG-2 Spike: two figures doing the basic 8 from a hand-written step JSON (biggest technical unknown).
- [ ] DG-3 Build an annotated test set of tango, milonga and vals recordings for beat tracker accuracy.
- [ ] DG-4 Find a qualified tango teacher to review all authored step content before release. Specific question for the basic 8: it is authored with the leader walking in line with the follower on counts 3, 4 and 6, not outside partner. Confirm or correct the foot positions.

- [ ] DG-5 Confirm with Sahil and the teacher how a milonga "count" is spoken in class. The app now assumes one count per 2/4 bar (2 beats), so walking on every beat is quick steps of half a count. Cheap to reverse: `Style.swift` meter plus `milonga.pause` in `author_steps.py`.

- [ ] DG-6 App rule from the beat tracker: pause the figures on `confidence` dropping, never on beat count. When music stops the tracker can place one tentative beat after the last onset (`agent-notes/audio.md`). Pin it in the plan task that wires the tracker to playback.
- [ ] DG-7 Tune the tracker's downbeat templates on real recordings once DG-3 exists. The synth uses tango beat 3 at 0.75 of beat 1 and milonga beat 2 at 0.6, a deviation from the plan's "accented 1 and 3" so the downbeat can be decided at all.
- [ ] DG-8 Confirm the tap correction behaviour with Sahil: taps set a lasting tempo hint (search within 8 percent, beats follow the tapped phase) until the next tap correction, rather than a one off overwrite.

## P2: Later projects (each needs its own design doc)

- [ ] DG-10 Project 2: camera instructor. Verify how well Apple Vision tracks two people in a close embrace.
- [ ] DG-11 Project 3: event calendar. `oslo.tango.no` returned HTTP 502 on 2026-11-30 and `tango.no` is a shop, so a reliable event source is still needed. Facebook events have no public API.
- [ ] DG-13 Watch companion, after project 1 ships. Wrist haptic on each beat, driven by the phone's tracked tempo and phase, with the watch running its own clock. Apple Watch first (same Swift code). Garmin Connect IQ (Monkey C) is possible but its haptic timing and phone link latency are unverified.
- [ ] DG-12 Project 4: partner finding and community on the CloudKit public database, with report, block, content filter, 18+.
