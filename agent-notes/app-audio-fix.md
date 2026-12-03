## app-audio-fix 2026-12-04 (DG-95)

### Commits
- b40c84d MusicLibrary: newSongStyle moved above canDelete's doc comment. canDelete has its doc and `@MainActor` back; newSongStyle has its own doc and `@MainActor` (it reads a SwiftData `UserSettings` fetched on the main context; both callers are in MusicLibraryView). No behaviour change: checked by compile only (the full app build in the run below).
- 3cb0c1c PracticeTimelineTests.tempoHintNamesTheCompetitionRange: hint at 124 and 132 is competition tempo, 123 slower, 133 faster.
- a5aff9a MicCapture.startActivatingSession stops a running recording (`if running { _ = try? stopEngine() }`) before the session setup, as the synchronous start does. Test MusicCaptureThreadTests.aStartWhileRecordingStopsTheOldRecordingBeforeTheSession (FakeCaptureEngine; SessionSetupProbe gained `holdAfter:` so the first start passes and the second is held).
- 0721610 Error propagation tests, all with a throwing injected session setup (`SessionSetupFailure`, defined in RhythmPlayerTests.swift):
  - RhythmPlayerTests.aFailedSessionSetupFailsTheStart, MusicSongPlayerTests.aFailedSessionSetupFailsTheStart, MicListenerSessionTests.aFailedSessionSetupFailsTheListening, MusicCaptureThreadTests.aFailedSessionSetupFailsTheRecording: the starter throws and nothing runs.
  - PracticeModelSessionTests.aFailedSessionSetupStops{TheRhythm,TheSong,TheMicrophone}WithItsError: `error` is "<source failure line>: <localizedDescription>", exactly as the synchronous catch wrote it before 88fb8fe; source, starting nil, phase .choosing, player not running.
  - MusicRecordingModelTests.aFailedSessionSetupShowsTheMicrophoneFailure: state .failed("The microphone could not start."), no tempURL or startingURL, no tap. SessionCapture gained `init(sessionSetup:)`.
  - MusicBeatTapSessionTests.aFailedSessionSetupSaysTheSongCouldNotPlay: failure "The song could not be played.", not playing.

### Falsification (measured, one batched run of the 8 touched suites, 65 tests: 54 passed, 11 failed)
Mutants applied together: hint `<` to `<=` and `>` to `>=`; `try?` on the offMain call in RhythmPlayer, SongPlayer, MicCapture; MicListener got `do { try await ... } catch { return }` instead of `try?`, because a `try?` mutant would go on to start the real input engine (microphone) on the device; MicCapture stop first line removed.
- tempoHint: failed at the 124 assertion (lower mutant) and the 132 assertion (upper mutant). The 123 and 133 assertions do not catch these two mutants; they pin the other side.
- All 10 new tests failed, each on its throw or state assertions (e.g. "an error was expected but none was thrown", model.error mismatch, `!engine.tapped && engine.stopCalls == 1` for the stop first test).
Restored: full DanceGuruTests 259 tests in 40 suites passed, 0 failed, no skips reported (249 before plus 10 new).

### Notes
- The item 4 commit (a5aff9a) was split from the item 3 test edits by temporarily removing the item 3 tests from the two shared files; that intermediate tree was not compiled on its own (it is a subset that uses nothing removed). The final tree is what the 259 test run built.
- Packages/DanceGuruAudio holds none of these starters (they live in App/Sources/Audio), so its package tests were not run: nothing in it changed.
