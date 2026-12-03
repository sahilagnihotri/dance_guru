# verify-audio (adversarial check of beat-audio, 2026-12-04)

Gates run by me:
- swift test --package-path Packages/DanceGuruAudio: 60 tests in 12 suites passed, 0 failed, 0 skipped.
- App unit suite (DanceGuruTests on 00006050-001A61DA1151401C) at HEAD 64aa074, clean tree: 249 tests in 40 suites passed, twice (before and after my mutations). The restored run recompiled AudioCapture, RhythmPlayer and SongPlayer with no Swift warnings (only the AppIntents metadata note).

Re-falsified:
- Ballroom template rotated to [0.55, 1.0, 0.55, 0.8]: findsBallroomDownbeatOnSourcedArrangement 18 of 18 fail (F 0.0). Restored, diff clean.
- Near flat template [1, 0.9, 0.95, 0.9]: all 21 ballroom cases pass. The worker's own caveat is true.
- Fixture melody note on beat 1 removed: fixtureMeasuresAsABallroomBar 3 of 3 fail (beat 3 measures loudest) and 11 of 18 downbeat cases fail. So the 1 versus 3 decision rests entirely on the authored assumption that a melody note opens every danced bar. Not circular on the template numbers, but the discriminating feature encodes the same belief as the template. Real audio is still the only real check (DG-92 stays open).
- RhythmPlayer ticket guard removed: RhythmPlayerTests.aStopWhileTheSessionComesUpCancelsTheStart fails (plus PracticeModelSessionTests.aStopWhileTheRhythmStartsLeavesPracticeStopped).
- MicCapture ticket guard removed: MusicCaptureThreadTests.aStopWhileTheSessionComesUpCancelsTheRecording and MusicRecordingModelTests.aCancelWhileTheSessionComesUpRecordsNothing fail.
- SongPlayer startActivatingSession made to swallow setup errors (try?): no test fails. Error propagation from the off main setup is untested in all four starters.
- Note: moving SongPlayer setup onto the main thread with a holding probe deadlocks the suite (the worker said so too); I stopped that run.

Findings:
- minor: no test that a throwing session setup makes startActivatingSession throw and leaves the player stopped.
- minor: MicCapture.startActivatingSession does not stop a running recording before activating the session off main (old start stopped the engine first, then set the category); the sync start still stops it afterwards.
- minor: iOS 27 activation deferral has no TODO ID yet.
- No setActive call remains on the main thread in App/Sources call sites: PracticeModel, SongRecordingModel and BeatTapModel all use startActivatingSession now. The synchronous starters keep configure on the calling thread for tests and as API.
