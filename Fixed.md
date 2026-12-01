# Fixed

## 2026-12-01

- Crash opening a lesson on My Mac (Designed for iPhone): SwiftUI `Stepper` recursed endlessly building its style and overflowed the main thread's stack. Replaced all three Steppers (Learn loop from and loop to, Practice tempo) with `CountStepper`, plain minus and plus buttons. `ScreenHostTests` hosts the first lesson (both roles) and Practice with the built-in rhythm inside the app on My Mac; both fail with `Stepper` back in CountStepper's body and pass restored. 78 unit tests green on My Mac, 0 skipped; full simulator run (unit and UI) green. Sahil's retest on the Mac is DG-23.

## 2026-11-30

- DG-6 Practice pauses on tracker confidence only, never on beats stopping: `PracticeSession` (DanceGuruKit Playback) pauses below 0.3 confidence, and `neverPausesOnBeatCountAlone` feeds 3 s of frozen beats at 0.8 confidence and expects it to stay locked. Falsified: a rule pausing when the last beat is over 0.6 s old fails that test. The session's other 6 tests caught 4 more mutations (no lock hold, start not on a downbeat, tempo drift extrapolated instead of counted, dip not resetting the hold).
- DG-17 Project regenerated with synced folders (Sahil ran `scripts/dev/gen-project.sh`). Plan task 10 Learn screen (a43414a plus the UI test change in the next commit) builds for iOS, and `xcodebuild test` on iPhone 17 passes every unit test and both UI tests. `testLearnScreenSwitchesRoleWithoutLosingThePlace` falsified three ways: role picker ignored, role switch restarting playback, review badge inverted; each failed, restored it passes. The test now pauses past count 1 so a restart cannot hide.
- DG-14 Xcode project generated (Sahil ran `scripts/dev/gen-project.sh`). App builds for the iOS simulator, and `xcodebuild test` on iPhone 17 (iOS 26.5) runs 12 unit tests and the UI test `testFirstLaunchAsksForRole`, all passing, 0 skipped. UI test falsified: with the role tap not saving, it fails; restored, it passes. Code at 5ec0fb5.
- Plan task 5: couple pose solver with two-bone leg IK (423fd30), after the validator rule that every step ends in its start shape plus cruzada and ochos fixes (8c59a35). Plan task 6: playback clock with speed clamp, count loops within the current phrase and tracker sync (c161673). 71 DanceGuruKit tests green, 0 skipped; every solver and clock behaviour falsified by mutation.
- DG-8 Tap correction: Sahil confirmed 2026-11-30 that taps keep a lasting tempo hint until the next tap correction. No code change, the tracker already does this.
- P1-T7 Practice rhythms and beat tracker (`Packages/DanceGuruAudio`), commits 774b5df, baedc80, 2c8dd65, 8b52b71, ae20f16, ce4e608, 84c6e53 by the audio worker. 32 tests pass in debug and release (rerun by the main session, 0 skipped). Synth accuracy: F 0.98 to 0.99 and tempo within 0.2 percent across tango 100 to 140, milonga 80 to 120, vals 140 to 200 BPM. 10 s of audio processed in about 0.002 s in release. Worker falsified every behaviour (`agent-notes/audio.md`); main session re-falsified the F-measure. Real music accuracy still unmeasured (DG-3).
- Plan task 4: release 1 step content (14cc7a7), milonga count fix (2ad6525), sequence generator (83abf0c). 49 DanceGuruKit tests, each behaviour falsified.

- DG-1 Project 1 design approved by Sahil and the implementation plan written (`documentation/plans/2026-11-30-tango-basics-plan.md`, commit 6dcd593).
