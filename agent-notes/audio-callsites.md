## audio-callsites 2026-12-04

Goal: move the app call sites onto the off main thread `startActivatingSession` starters from e118ae6, so AVAudioSession.setActive leaves the main thread.

### What changed (commit 88fb8fe, test fix 6d79dba)
- PracticeModel: `listen()`, `useBuiltInRhythm()`, `useSong(...)` and `setTempo(_:)` start through `listener/player/songPlayer.startActivatingSession`. They stay callable from PracticeView unchanged; the three non async ones now return a discardable `Task` that ends once audio plays, fails or is stopped. A model `generation` bumped by every start and stop means `source` and `phase` change only once audio really plays, and a stop (or newer start) during start up wins. `starting` records the source coming up.
- Tempo change: `setTempo` restarts the rhythm without a stop first, so the tempo control (shown while `source == .builtIn`) stays on screen during the restart, and it also restarts when the rhythm is still starting (`starting == .builtIn`). Without that, a second stepper tap during the start window was dropped and the rhythm played the old tempo.
- PracticeModel gained injectable `listener`, `player`, `songPlayer` and `micPermission` init parameters (defaults are the real ones).
- SongRecordingModel: `try await capture.startActivatingSession(to: url)`. State stays `.idle` until the capture really starts. `startingURL` refuses a second start while the first comes up; `cancel()` during start up stops the capture (MicCapture.stop bumps its ticket) and discards the file; a generation guard keeps a late start or a late error from overwriting the cancel.
- ScreenHostTests now awaits `useBuiltInRhythm().value` before checking `source`.

### Tests (App/UnitTests, device 00006050-001A61DA1151401C)
All use offline engines or FakeCaptureEngine and SessionSetupProbe; none touch the real audio session.
- RhythmPlayerTests.swift, `PracticeModelSessionTests`: theBuiltInRhythmSetsUpTheSessionOffTheMainThreadThenShows, aStopWhileTheRhythmStartsLeavesPracticeStopped, aTempoChangeWhileTheRhythmStartsPlaysTheNewTempo, aSongSetsUpTheSessionOffTheMainThreadThenShows, aStopWhileTheSongStartsLeavesPracticeStopped, aStopWhileTheMicrophoneStartsLeavesPracticeStopped (mic: only the stopped path, a full start needs the microphone).
- MusicRecordingModelTests.swift: recordingSetsUpTheSessionOffTheMainThread, aCancelWhileTheSessionComesUpRecordsNothing. `SessionCapture` wraps a MicCapture on a FakeCaptureEngine; its synchronous `start(to:)` only counts.

### Falsification (measured)
- A. Call sites reverted to the synchronous starters (players with `activateSession: false` so the revert could not reach the real session; recording with `capture.start(to:)`): 7 of 8 FAILED (all except the tempo test, which is about `starting`, not the starter). The mic revert started the real input engine without touching the session; harmless, stopped by the test.
- B. PracticeModel generation guard replaced by `_ = mine`, `starting == .builtIn` removed from setTempo, SongRecordingModel post await guard and `startingURL` refusal removed: FAILED aStopWhileTheRhythmStarts, aTempoChange, aStopWhileTheSongStarts, aStopWhileTheMicrophoneStarts, aCancelWhileTheSessionComesUp.
- C. Only the SongRecordingModel post await guard removed: aCancelWhileTheSessionComesUpRecordsNothing FAILED.
- First run of B hung: with the refusal gone, the test's awaited second start waited on the held probe forever. Fixed in 6d79dba (second start runs in a Task, probe released twice), rerun gave the failures above.
- Restored: app unit suite 247 tests in 39 suites passed (239 before plus the 8 new), 0 failed; the summary reports no skips.

### BeatTapModel (commit 3e9e0a5, files granted by team-lead)
- `SongClock.begin` is async; SongPlayer's conformance awaits `startActivatingSession(file:)`. `BeatTapModel.start` returns a discardable Task; `playing` turns on only once the song plays; a generation bumped by start, stop and song end makes a stop during start up win. SongDetailView call sites unchanged (they discard the task). No other SongClock or BeatTapModel.start callers exist.
- Existing MusicBeatTapTests now await `start(...).value`; FakeSongClock.begin is async.
- New `MusicBeatTapSessionTests` (real SongPlayer, offline engine, SessionSetupProbe): playingSetsUpTheSessionOffTheMainThreadThenTurnsOn, aStopWhileTheSongStartsLeavesTheSheetStopped.
- Falsified: conformance back to `try start(file: file, activateSession: false)`: both FAILED. Model guard replaced by `_ = mine`: aStopWhileTheSongStarts FAILED. Restored: 249 tests in 40 suites passed, 0 failed, no skips reported.
- Device runs: three "Test crashed with signal kill before establishing connection" in a row at 00:23 to 00:24, also on a single suite. Control: committed HEAD without my edits ran RhythmPlayerTests fine, then my edits restored also ran fine, then the full suite passed. So transient (device or a sibling's concurrent edit), not this change.

### Not done
- The device console warning cannot be checked from here (needs a device console while using the app). Proposed TODO: run Practice (built-in, song, mic), Record a song and the tap the beat sheet on a device, and confirm "setActive ... on the main thread" no longer appears.
