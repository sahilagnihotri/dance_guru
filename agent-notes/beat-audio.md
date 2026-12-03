## beat-audio 2026-12-03

### DG-92 ballroom downbeat template

Where it lives: `BeatTracker.accentTemplate`, Packages/DanceGuruAudio/Sources/DanceGuruAudio/BeatTracker.swift, case `.ballroomTango`, raw 1, 0.55, 0.8, 0.55 (centred before use). RhythmSynth uses the same numbers for its ballroom clicks.

Real audio in the repo: none. `find` for wav, m4a, caf, mp3, aif, flac outside DerivedData and .git returned nothing. So nothing here is tuned on real music.

Sources read (descriptions, not recordings):
- https://www.ballroompages.com/ballroom-music/tango-music/ : "Ballroom Tango music is usually written in 2/4 and is sometimes counted in 4/4", "Sharp, march-like accents; strong, steady pulse". Gives no beat numbers.
- https://www.soundbrenner.com/blogs/articles/tango-rhythm and .../rhythm-library-tango-rhythm : 4/4 accompaniment "may emphasize all four beats" (marcato); habanera onsets 1, a of 1, 2, and of 2 in 2/4; ballroom tango "has its own performance conventions".
- https://rounddancing.net/dance/articles/guest/rotscheid/differencesinrhythms.html : "Tango (like Foxtrot) has all even accents", round dance context, not International Standard.
- https://en.wikipedia.org/wiki/Tango_music : Jalousie uses the generic milonga (habanera) rhythm.
- https://en.wikipedia.org/wiki/Ballroom_tango : says nothing about the music.
No source found that gives numeric accent levels per quick, or that says "beats 1 and 3 accented" for International Standard tango. The 1 and 3 emphasis follows from 2/4 written, 4/4 counted: quicks 1 and 3 are the written downbeats. Beat 1 over beat 3 rests on hypermeter (the first of a pair of written bars opens the phrase), which is general music theory, not a ballroom source.

Decision: template kept at 1, 0.55, 0.8, 0.55, comment added citing the reasoning. Analysis: with a template of shape (a, b, c, b), phase 0 versus phase 2 is decided by m0 > m2 alone (the 2 and 4 terms cancel), so the numbers only matter for 1 versus 2 or 4 confusions.

Fixture: Packages/DanceGuruAudio/Tests/DanceGuruAudioTests/BallroomTangoDownbeatTests.swift, `BallroomArrangement`. Independent of the template: it never reads it, and every layer plays at equal loudness on every hit. Layers: staccato A minor chord (on 2 and 4 for oom-pah, or on all four for marcato), bass on written downbeats 1 and 3 (oom-pah) or a habanera bass per 2/4 bar, a melody note on each danced downbeat (hypermeter), 10 ms band jitter, low noise.
Measured onset strength per quick (peak in plus or minus 30 ms, normalised), 128 bpm, 16 bars:
- oom-pah, chords on 2 and 4: 1.00, 0.26, 0.57, 0.28
- oom-pah, chords on all four: 1.00, 0.26, 0.60, 0.28
- habanera bass, chords on all four: 1.00, 0.42, 0.60, 0.50
With the melody note moved to beat 3, beat 1 measures 0.51 to 0.52 against beat 3 at 1.0, so in this fixture 1 versus 3 rests entirely on the phrase layer. That is the honest weak point: on real music where the phrase start is not louder, 1 and 3 will be close.

Tests (Swift Testing, DanceGuruAudio):
- fixtureMeasuresAsABallroomBar, 3 cases. Falsified: melody moved to k == 2, all 3 cases FAIL (beat 1 at 0.51), restored, PASS.
- findsBallroomDownbeatOnSourcedArrangement, 18 cases: 3 variants, 124, 128, 132 bpm, skip 0 to 3 beats (phase shifted copies; skip 2 is the 1 versus 3 case). Tempo within 3 percent and downbeat F at least 0.9. Falsified: template swapped to 0.8, 0.55, 1.0, 0.55, all 18 FAIL with downbeat F 0.0, restored, PASS.
- Sensitivity, not committed: template 1, 0.9, 0.95, 0.9 also passes all 18. So the fixture pins the order, not the numbers.

### Deferrals
- Proposed TODO: Tune the ballroom tango template numbers (BeatTracker.accentTemplate) on annotated real ballroom tango recordings once DG-3 has them; today only the order 1 > 3 > 2 = 4 is pinned, from descriptions (fold into DG-7).
- Proposed TODO: Measure on real ballroom tango whether beat 1 is reliably stronger than beat 3; if not, the tracker needs a phrase or harmony cue to tell them apart (the fixture relies on a melody note opening each bar).

### Item 2: AVAudioSession setActive on the main thread

Async activation API: the iOS 27.2 SDK header (AVFAudio AVAudioSession.h line 278) has `activateWithOptions:completionHandler:` but marks it `API_AVAILABLE(ios(27.0))`. The deployment target is iOS 26.0, so it is not usable without an availability branch; not used.

What changed (App/Sources/Audio, App/Sources/Music/AudioCapture.swift):
- `AudioSessionActivation` (in SongPlayer.swift, no new App files): `configure(.playback | .measurement)` holds the setCategory and setActive code the four call sites had duplicated, and `offMain` runs a setup closure on a detached task and awaits it.
- RhythmPlayer, SongPlayer, MicListener, MicCapture each gain `startActivatingSession(...) async throws`: activate off the main thread, then call the existing synchronous start with `activateSession: false`. Order is unchanged: session active before the engine starts. A ticket bumped by every start and stop makes a stop (or a newer start) during the activation win, so a cancelled start never plays.
- The synchronous `start` methods are unchanged in behaviour (they still activate on the calling thread), so existing callers and tests keep their timing.
- `AudioCapture` protocol gets `startActivatingSession(to:)` with a default that calls `start(to:)`, so SynthCapture and test fakes need no change.

The device warnings stay until callers move to the async starters. The callers are outside my paths (cross owner request below).

Tests (App/UnitTests, on device 00006050-001A61DA1151401C), all with an injected session setup, so no test touches the real audio session:
- RhythmPlayerTests: startActivatingSessionSetsUpOffTheMainThreadThenPlays, aStopWhileTheSessionComesUpCancelsTheStart
- MusicSongPlayerTests: startActivatingSessionSetsUpOffTheMainThreadThenPlays, aStopWhileTheSessionComesUpCancelsTheStart
- MusicCaptureThreadTests: startActivatingSessionSetsUpOffTheMainThreadThenRecords, aStopWhileTheSessionComesUpCancelsTheRecording
- MicListenerSessionTests (in RhythmPlayerTests.swift): aStopWhileTheSessionComesUpCancelsTheListening. Only the cancelled path: a full start needs the microphone.
App unit suite: 238 tests in 38 suites passed, 0 failed, 0 skipped lines in the result bundle; all 7 new tests found by name in the bundle as passed.

### Cross owner requests
- PracticeModel (App/Sources/Practice/PracticeModel.swift lines about 51, 63, 83): switch `listener.start(style:)`, `player.start(style:bpm:)` and `songPlayer.start(file:)` to `try await ...startActivatingSession(...)` from an async context. This is what removes the setActive main thread warnings.
- SongRecordingModel (App/Sources/Music/SongRecordingModel.swift about line 94): `try await capture.startActivatingSession(to: url)`.
- BeatTapModel in App/Sources/Music/SongDetailView.swift uses `SongPlayer.start(file:)`: same switch.

### Deferrals (item 2)
- Proposed TODO: Move PracticeModel, SongRecordingModel and BeatTapModel onto the `startActivatingSession` starters so AVAudioSession.setActive leaves the main thread, then confirm on a device that the "UI unresponsiveness" warning is gone.
- Proposed TODO: When the deployment target reaches iOS 27, consider AVAudioSession.activate(options:completionHandler:) in AudioSessionActivation.offMain instead of a detached task.

### Item 2 falsification (after commit e118ae6)
- Ticket guards replaced by `_ = mine` in all four starters: the 4 cancel tests FAILED (RhythmPlayer, SongPlayer, MicCapture, MicListener). Restored.
- `offMain` changed to call setup inline: the 3 off main tests still PASSED. That is expected. A nonisolated async function already runs off the main actor (SE-0338), so inline is not a regression. The real regression is setup on the main actor.
- `offMain` changed to `try await MainActor.run { try setup() }`: the 3 off main tests FAILED (RhythmPlayer, SongPlayer, MicCapture). Restored. The MicListener off main assertion sits only in its hold test and was not falsified separately, because a held setup on the main actor would deadlock the test.
- Restored code: app unit suite 239 tests in 38 suites passed, no skips reported; DanceGuruAudio 60 tests in 12 suites passed, 0 skipped.
- Swift Testing ids for `-only-testing:` need the trailing `()`. Without it xcodebuild runs 0 tests and reports success.
