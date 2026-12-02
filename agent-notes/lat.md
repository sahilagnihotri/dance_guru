
## 2026-12-02 lat: DG-49 RhythmPlayer output latency

Change: `RhythmPlayer` (App/Sources/Audio/RhythmPlayer.swift) now takes `init(engine:latency:)`, default latency reader `SongPlayer.outputLatency` (AVAudioSession.outputLatency on iOS, 0 elsewhere). `seconds` = `max(0, sampleTime / sampleRate - latency())`, same as SongPlayer. `start(style:bpm:activateSession:)` gained `activateSession` (default true) so tests render offline.

Tests: App/UnitTests/RhythmPlayerTests.swift (3 tests: zero latency reads samples played, 0.25 s latency reads 1.75 s after 2 s and 0 after 0.1 s, stopped player has no time). Offline manual rendering, no real session. Run on My Mac: all pass, 0 skipped.
Falsified: removed `- latency()`; `theOutputLatencyIsTakenOffSoFiguresMatchTheClick` FAILED (reported in Failing tests); restored; passes. MusicSongPlayerTests and PracticeTimelineTests still pass.
No UI tests changed.

Apple docs (developer.apple.com/tutorials/data/documentation/avfaudio/...):
- AVAudioSession.outputLatency: "The latency for audio output, in seconds." Discussion only: "Using an AirPlay-enabled device for your audio content can result in a 2-second delay."
- AVAudioSession.ioBufferDuration: "The current I/O buffer duration, in seconds." No discussion.
- AVAudioNode.lastRenderTime: "The most recent render time." nil if the engine is not running or node unconnected. playerTime(forNodeTime:): time relative to the player's start, nil if not playing.
Conclusion: the docs do not say whether outputLatency already includes the I/O buffer, nor whether the render timestamp is taken before or after the buffer. So ioBufferDuration is NOT subtracted for either player: UNVERIFIED. Double subtraction risk if outputLatency includes it; under-correction by about 5 to 23 ms (typical buffer) if not. Decide on the phone by ear/measurement against a loopback (DG-49 stays open for that, plus Bluetooth check). A code comment in RhythmPlayer.seconds records this.

Note: build was blocked twice by a sibling's half-edited StepListView.swift; waited and retried.
