# TODO

Last Updated: 2026-11-30
Live version: none (nothing built yet)

## 2026-11-30: project 1 core in progress

- Design approved. Plan: `documentation/plans/2026-11-30-tango-basics-plan.md`. Dispatch state in `tasks.md`.
- Done in DanceGuruKit: plan tasks 1 to 3 (musical time, step model and library, validator), 35 tests green, each falsified.
- In progress: plan task 4 (step content, sequence generator) in the main session; plan task 7 (rhythms, beat tracker) by the audio worker in `Packages/DanceGuruAudio`.
- Running tests inside the Claude Code sandbox: only the bare `swift test --package-path Packages/<name>` works. `scripts/dev/test.sh` hits "Operation not permitted" on `.build` there, so it is for a normal terminal.
- Backend decided: CloudKit (Sahil's call).

## P1: Project 1, Tango basics

- [ ] DG-2 Spike: two figures doing the basic 8 from a hand-written step JSON (biggest technical unknown).
- [ ] DG-3 Build an annotated test set of tango, milonga and vals recordings for beat tracker accuracy.
- [ ] DG-4 Find a qualified tango teacher to review all authored step content before release. Specific question for the basic 8: it is authored with the leader walking in line with the follower on counts 3, 4 and 6, not outside partner. Confirm or correct the foot positions.

## P2: Later projects (each needs its own design doc)

- [ ] DG-10 Project 2: camera instructor. Verify how well Apple Vision tracks two people in a close embrace.
- [ ] DG-11 Project 3: event calendar. `oslo.tango.no` returned HTTP 502 on 2026-11-30 and `tango.no` is a shop, so a reliable event source is still needed. Facebook events have no public API.
- [ ] DG-12 Project 4: partner finding and community on the CloudKit public database, with report, block, content filter, 18+.
