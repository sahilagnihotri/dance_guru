# music worker (DG-37)

## Log (append only)

### 2026-12-02: design, no code
- Plan written: documentation/plans/2026-12-02-music-library/plan.md.
- Apple docs read through the developer.apple.com documentation JSON (the HTML pages render empty to a fetch): SHLibrary, SHLibrary.items, addItems, removeItems, SHManagedSession, its state, result, results, prepare, SHSession, matchStreamingBuffer, SHSignatureGenerator, append(_:at:), generateSignature(from:), SHMediaItem, appleMusicURL, artworkURL, SHMediaLibrary, SHError.Code, the built in microphone article. Plus the account help page for the ShazamKit App Service and the WWDC23 10051 transcript.
- Key findings: an app reads only the SHLibrary items it added itself (WWDC23 10051), so the dancer's Shazam history cannot be browsed. Catalog matching needs the ShazamKit App Service ticked on the App ID. SHMediaLibrary is deprecated in iOS 18. signature(from: AVAsset) exists from iOS 16, so a saved file can be named after recording. SHManagedSession records the mic itself and cannot match our own signatures.
- Unverified: an entitlement key for ShazamKit (help page lists only the App ID checkbox), ShazamKit behaviour in the Simulator and on My Mac, signature length limits.
- Spotify: the iOS SDK is App Remote only (playback stays in the Spotify app), so a Spotify song can only reach Dance Guru through the microphone.
- Code facts: BeatTracker keeps frozen beats for the whole stream, so feeding a whole file gives a whole song grid. Info.plist mic text says nothing is recorded except practices; it must change for songs.
- No measurements yet (no code).

### 2026-12-02: component 2, BeatGrid and SongAnalysis (DanceGuruAudio)
- BeatGrid numbers beats by the gap between them (a gap of two beat lengths counts two), so a beat the tracker missed does not shift the bar count. `decode` returns nil for a newer `version`.
- SongAnalysis feeds a fresh BeatTracker in 4096 sample chunks. Deviation from the plan: confidence is the MEDIAN of the tracker's confidence over the song, not its final reading. Reason, measured: the live confidence looks at the last second of audio, so a recording ending in 4 s of silence scored confidence 0.0 and was unusable (test trailingSilenceKeepsTheSongUsable fails with the final reading).
- Measurement: 240 s synth tango analysed in 0.06 s in a release build (`swift test -c release`) on My Mac, 3.9 to 5.3 s in debug with the suite running in parallel. Plan bar was under 10 s release.
- Falsified (each failed, then passed once restored): origin forced to 0 (beatIsZeroAtTheFirstDownbeat, beatIsNegative... fail); beat numbers by raw index (aMissedBeatKeepsTheCount fails); version check removed (aNewerFormatIsNotMisread fails); analyse only the last 20 s (findsEveryBeatOfAWholeSong and findsOtherStyles fail, F 0.0); confidence forced to 1 (noiseIsNotASong fails; silence gives no estimate at all so silenceIsNotASong passes either way); final confidence instead of median (trailingSilenceKeepsTheSongUsable fails).
- Suite: DanceGuruAudio 48 tests in 10 suites passed, 0 skipped.

### 2026-12-02: component 3, SavedSong (DanceGuruStore)
- SavedSong added to DanceGuruSchema.models. One field beyond the plan: `titleTypedByUser` (Bool, default false), the stored half of `isNamed` ("title typed by the user" needs a flag; it also stops a later Shazam match overwriting a typed title).
- Falsified: SavedSong removed from `models` (theSchemaHoldsSongs and insertAndFetch fail, fetch count 0); origin fallback changed to .imported (unknownRawValuesFallBack fails); isNamed ignoring the typed flag (namedByShazamOrByTheDancer fails). Restored, all pass.
- Suite: DanceGuruStore 14 tests in 2 suites passed, 0 skipped.
- Sahil's action stays as in the plan: deploy the CloudKit schema with SavedSong before a TestFlight build.

## 2026-12-02 Component 4: SongFiles, MusicLibrary, AudioFileReader

- `SongFiles` mirrors `RecordingFiles`: Documents/Music, a temp `UITestMusic` folder under UI tests,
  `song-<UTC date>.m4a` names with a counter on collision, and a `<name>.beats.json` sidecar.
- `MusicLibrary.save` runs first and only moves and records the file, so a failed analysis or match
  can never lose a recording. `analyse` is `@concurrent` and reads the file off the main actor.
- `MusicLibrary.grid(for:)` re-analyses when the sidecar is missing or from a newer format, and returns
  nil when the audio is not on this device (a song synced from another device).
- `AudioFileReader` (any decodable file to mono Float at any rate, with start and duration) and
  `AudioFileWriter` (AAC m4a, or 16 bit wav by extension) were pulled forward from component 8 because
  the library tests need real audio files on disk.
- Measured: a 30 s synth tango at 120 BPM, written as AAC 96 kbit/s and read back, analyses to within
  1.5 BPM and is usable; a 30 s vals at 165 re-analysed with the vals prior lands within 3 percent.
- Falsified, each failing its own test and passing once restored: copy instead of move, sidecar left on
  delete, rename not setting the typed flag, bpm copied from an unusable grid (the first version of
  that test used an empty grid whose bpm is already 0 and could not fail; rewritten), missing grid not
  re-analysed, missing exists guard on another device's song, setStyle not re-analysing, reader
  ignoring the asked sample rate.
- A guessed date in a fixture comment was wrong (it said 10:13 UTC; `date -u -r 1796000000` gives
  00:53). Fixed from the command output.
- One test run failed with "A coordinated install exists for this identity, but it's scoped to a
  different process": a concurrent install by the sibling worker. A plain retry passed.

## 2026-12-02 Component 5: AudioCapture, MicCapture, SynthCapture

- `RecordingBox` (lock protected, `@unchecked Sendable`) owns the AVAudioFile. The tap only calls
  `box.write`; `MicCapture.installTap` is a `nonisolated static func`, as in `MicListener`.
- Found by running: opening the AAC file in the format passed to `installTap` and writing the tap's
  buffers failed with AVAudioFile error -50 (format mismatch) on the offline engine. The box now opens
  the file on the first buffer, in that buffer's own format. The real mic path gets the same guard.
- Measured: an offline engine tap delivers 100 ms buffers (4410 frames at 44.1 kHz) after the render
  returns, and trails it: 22 renders of 4096 frames (2.04 s) put 1.6 s into the tap. The test checks
  that what reached the tap is in the file and lies between 70 and 100 percent of the render.
- `SynthCapture` writes a 120 BPM tango for as long as the recording ran, and takes the real mic
  permission by default, so a UI test can still refuse it.
- Recording cap: 8 minutes (`MicCapture.maximumSeconds`), enforced in the box.
- Falsified: tap without `nonisolated` (both tap tests fail, the run traps), cap removed (limit test
  fails), SynthCapture reporting 0 seconds (synth test fails). Each passed once restored.

## 2026-12-02 Component 6: SongMatcher, SongMatch, ShazamMatcher, FakeMatcher

- API checked against the iOS SDK headers and swiftinterface, not memory: `SHSession.result(from:)`
  async returning `.match/.noMatch/.error(error, signature)`, `SHMatch.mediaItems`, the SHMediaItem keys
  (`SHMediaItemTitle`, `Artist`, `ShazamID`, `AppleMusicURL`, `ArtworkURL`),
  `SHSignatureGenerator.appendBuffer:atTime:error:` and `signature`, `SHErrorCodeSignatureDurationInvalid
  = 201`, and `SHLibrary.default.addItems(_:) async throws`.
- Windows: 12 s at 20 percent, then the start, then 60 percent, each clamped to fit the song; a song
  shorter than 12 s is tried once from the start. A duration error moves to the next window; any other
  error is thrown, and the recording model keeps the song with its dated title.
- `MusicLibrary.apply(match)` keeps a typed title and artist but always stores the Shazam id, artwork
  and Apple Music link.
- No unit test calls the real Shazam service (the network, and an App ID service that is not yet
  ticked). The real matcher is covered only by the hand check on the iPhone.
- Falsified: title and artist swapped (both mapping tests fail), the window clamp removed (windows test
  fails), the typed title guard removed (keeps title test fails). Each passed once restored.

## 2026-12-02 Component 7: SongRecordingModel and MusicFactory

- Order: stop, check at least 10 s, save (the file moves into Music and the record is inserted),
  then analyse, then ask Shazam. A Shazam failure or no match ends in `.done` with the dated title,
  never in an error. Too short and cancel both remove the temporary file and save nothing.
- `MusicFactory` picks SynthCapture and FakeMatcher under UI tests (and SynthCapture on a Mac running
  the iOS app), MicCapture and ShazamMatcher otherwise, and the UITestMusic folder under UI tests.
- The first version of the save before Shazam test missed its mutation: the spy kept the last call,
  and a correct call after the save overwrote the early one. The spy now keeps the first call only.
- Falsified: minimum length ignored (too short test fails), Shazam asked before the save (save before
  Shazam test fails, after the spy fix), cancel keeping the temporary file (cancel test fails). Each
  passed once restored.

## 2026-12-02 Component 8: SongImport

- `SongImport.convert` opens the security scope, reads the whole file as mono 44.1 kHz floats and
  writes mono AAC m4a. The picked file is left in place. `SongRecordingModel.importFile` then saves it
  as `imported` and runs the same analyse and name step as a recording.
- New beyond the plan: a 20 minute limit (`AudioFileError.tooLong`). The whole file is held in memory
  for conversion and again for analysis, about 10 MB a minute, so a long DJ mix is refused rather
  than risking memory pressure. Streaming conversion and analysis would lift it (returned as a
  deferred item).
- Falsified: copy instead of convert (the AAC format check fails), length guard removed (limit test
  fails), the import failure message replaced by the generic save message (text file test fails).
  Each passed once restored.

## 2026-12-02 Component 9: Library Videos or Songs, music views, MusicUITests record part

- Library tab: `library.kind` segmented picker over `VideoLibraryView` (the old list, unchanged
  identifiers) and `MusicLibraryView`, inside one NavigationStack titled Library. Tab icon
  `books.vertical`. Info.plist microphone text now says songs are recorded only on Record a song.
- `SongRecordView` starts recording as soon as the sheet opens, shows `music.timer`, `music.level`,
  `music.hint`, a style picker (`music.recordStyle`, not in the plan: the style sets the tempo prior
  used by the analysis), `music.stop`, `music.cancel`, then `music.progress`, and closes on done.
- `SongDetailView`: artwork, title, artist, tempo or "Beat not found", style (re-analyses), rename
  sheet, `music.identify` (new `SongRecordingModel.name`), Apple Music link, delete. No share button.
- MusicUITests: record 12 s with the mic allowed, the row is "Test Tango", tempo "120 BPM", delete
  empties the list; refused mic shows `music.micDenied` and Open Settings and saves nothing.
- Falsified: UI test fake matcher answering nothing (record test fails on the title), refused
  permission ignored (refused mic test fails). Both passed once restored.
- Simulator contention: from 18:55 the load average was 95 and runs failed with "Test crashed with
  signal kill before establishing connection", including LibraryUITests that passed alone at 19:00.
  There is no slot lock for the simulator in scripts/dev (returned as a deferred item).

## 2026-12-02 Component 10: practise to a saved song

- `SongPlayer` (App/Sources/Audio) plays a saved song once on an AVAudioPlayerNode. Seconds come from
  the player's sample clock, as `RhythmPlayer` does. The end callback is built in a nonisolated
  static func and hops to the main actor with a weak reference and a generation guard, so the end
  of an earlier song never stops a later one.
- `PracticeTimeline.songBeat` reads the song's own beat grid (no average tempo), nil when the grid is
  unusable or past the end. New `PracticeSource.song(UUID)` and phase status "Dancing to <title>".
- `PracticeModel.useSong` refuses a grid with no usable beat, and `songUnavailable` explains a song
  whose audio stayed on another device (the CloudKit row syncs, the file does not).
- `AppNavigation` (RootView) lets the song detail's `music.practise` switch to the Practice tab and
  play the song. Practice also offers `practice.useSong` with a sheet of songs that have a beat and
  audio on this device. The tempo stepper shows only for the built-in rhythm.
- Falsified: songBeat replaced by the built-in beat (both song beat tests fail), seconds always 0
  (sample clock test fails), stop leaving running set (stopped player test fails), status without
  the title (title test fails), a non audio file swallowed instead of thrown (non audio test fails),
  the song player never started (UI test fails on the moving count at line 51). Each passed once
  restored.
- The UI test failed once at the timer wait with no crash report and 91% free memory, load average
  about 100. `recordASong` now waits for `music.hint` (recording started) before the timer, with
  30 s for the timer. Under a load average of 175 three UI tests were killed with "Test crashed with
  signal kill"; the same suites passed (5 tests) once the load dropped.

## 2026-12-02 Component 11: add to my Shazam library

- SDK checked (iPhoneOS27.2): `SHLibrary.default.addItems(_:) async throws` (iOS 17) and
  `SHMediaItem(properties:)`. `SHMediaLibrary` is deprecated in favour of `SHLibrary`.
- `ShazamLibraryAdder` protocol with `SystemShazamLibrary` and `FakeShazamLibrary`; the factory
  gives the fake under UI tests, so no test reaches the real library. Only songs Shazam named
  (a `shazamID`) are sent, as the Shazam name, never the recording. Blank fields are left out.
- `music.addToShazam` on the song detail shows only with a shazamID; the result appears in
  `music.message` (renamed from `music.error`, since it now also says when it worked).
- Falsified: the shazamID guard removed (unnamed song test fails), blank artist sent (item test
  fails), the real library under UI tests (factory test fails), the add skipped (named song and
  refusal tests fail), a refusal reported as success (refusal test fails), the message never set
  (record UI test fails at the message, line 118). Each passed once restored.
- Not run against the real library: whether an entitlement or capability is needed for
  `SHLibrary.addItems` is unverified (hand check).

## 2026-12-02 review fixes

### Failed microphone start left its tap installed
Confirmed by execution: with the old `start`, a `begin` whose start throws and a second tap install on the
same bus crash the test runner (`aFailedStartTakesItsTapOffAgain` fails). Fix: `MicCapture.begin` removes
any tap before installing and removes it again (and closes the box, deletes the file) when the start
throws. Falsified each removal separately: without the catch removal `aFailedStartTakesItsTapOffAgain`
fails, without the removal before install `startingOverALeftoverTapStillRecords` fails. MusicCaptureThreadTests
5 passed, 0 skipped, 0 failed with the fix.

### A song on another device could be deleted from here
Confirmed by execution: with the guard disabled, `aSongOnAnotherDeviceIsNotDeletedFromHere` fails (the
record is deleted). The old test `deletingASongWhoseFileIsGoneIsNotAnError` asserted that behaviour as
correct and is replaced. Fix: `MusicLibrary.canDelete` (audio present on this device) guards
`MusicLibrary.delete`; list rows use `.deleteDisabled`, the detail Delete button shows only when the
audio is here, and deleting asks for confirmation (`music.confirmDelete`). MusicLibraryTests pass with
the guard. The UI step in `testRecordNameAndDeleteASong` was not verified: the simulator runner was
killed twice (once waiting for the dialog, once before connecting) at load averages 64 to 110.
A record whose recording device is gone for good can no longer be deleted anywhere (deferred).

### The 8 minute cap was never acted on
Confirmed by reading and grep: `RecordingBox.reachedLimit` had no caller in App/Sources. Fix: `reachedLimit`
on `AudioCapture`, `SongRecordingModel.stopIfFull`, polled every 0.5 s by the recording sheet.
`SynthCapture` takes a `limit` for tests. `aFullRecordingStopsAndSavesItself` falsified both ways (never
stops: fails; stops regardless of the limit: fails at "not full yet"). MusicRecordingModelTests pass.

### Interruptions and leaving the app went unsaid
Partly confirmed by reading: Info.plist has only `remote-notification` in UIBackgroundModes, and nothing
observed `AVAudioSession.interruptionNotification` or engine configuration changes, while the timer
counted the wall clock. Fix: `MicCapture` watches interruptions (began) and configuration changes and
sets `interrupted`; the model sets `leftApp` when the scene goes to the background while recording;
the sheet shows `gapWarning` (`music.gap`), tells the dancer to stay on the screen, and the timer shows
`capture.seconds` (audio actually written) instead of the wall clock. Falsified: dropping the
`interrupted = true` fails `anInterruptionMarksTheMicRecording`; uncapping `SynthCapture.seconds` fails
`synthSecondsFollowTheRecordingUpToTheLimit`; dropping the `leftApp` reset on start, or the warning
itself, fails `leavingTheAppWarnsOfAGap`. Not done: the `audio` background mode (Apple documents it
only as playing audible content, so whether it covers recording is unverified and an App Review call),
and restarting the engine after a configuration change.

### UI test for the delete confirmation
`testRecordNameAndDeleteASong` passed alone at a load average near 11 (it also confirms the timer
reaches 0:12 from recorded seconds). The confirm button matched two nested elements, so the test taps
`.firstMatch`. Falsified: with Delete acting on one tap the test fails at "a recording is not deleted
on one tap". The whole MusicUITests suite run together failed or was killed before connecting three
times while a sibling shared the simulator; each test run alone passed.

### The song's beat ran ahead of what the dancer hears
Confirmed by grep: nothing in App/Sources or DanceGuruAudio read `outputLatency`, and `SongPlayer.seconds`
was the sample clock of the last rendered buffer. Fix: `SongPlayer` takes a `latency` reader (default
`AVAudioSession.outputLatency` on iOS, 0 elsewhere) and subtracts it, clamped at 0. Falsified: without
the subtraction, and separately without the clamp, `theOutputLatencyIsTakenOffSoFiguresMatchWhatIsHeard`
fails. Not done: `RhythmPlayer` (built-in rhythm) has the same lack of compensation; whether
`ioBufferDuration` should also be subtracted was not verified, so it is not.
