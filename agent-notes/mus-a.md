# mus-a notes

## 2026-12-02 mus-a: DG-48 orphan songs

Rule chosen (simplest safe): a song whose audio is not on this device gets a "Remove from library" button on its detail screen, behind a confirmation dialog. `MusicLibrary.removeFromLibrary` deletes only the record and throws `RemoveError.audioIsHere` if the audio exists here, so the audio-holding device keeps using `delete` (which removes audio, grid and record). The dialog says the song leaves the list on every device and that a device still holding the recording keeps it out of sight.
Why not a time-based rule or a Settings cleanup: no reliable "last seen" signal exists on a synced record, and a timer could delete a record a second device still needs. A deliberate tap with a clear confirmation is the safe rule.
Known remainder: if the audio is on device A and the dancer removes the record on device B, A keeps an unlisted file in Documents/Music. Not swept by anything. Needs a TODO.md ID from the main session (suggest: sweep Documents/Music for files with no SavedSong record, offered in Settings).
Files: App/Sources/Music/MusicLibrary.swift, SongDetailView.swift (identifiers music.remove, music.confirmRemove), App/UnitTests/MusicLibraryTests.swift.
Tests added: aSongWhoseAudioIsGoneCanBeRemovedFromTheLibrary, aSongWithItsAudioHereIsNotRemovedFromTheLibrary.
Falsified: deleted the `audioIsHere` guard, MusicLibraryTests failed in aSongWithItsAudioHereIsNotRemovedFromTheLibrary, restored, passed. First test cannot fail without removing the removal itself (trivial), counted as covering the happy path only.
Result: MusicLibraryTests 16 passed, 0 failed, 0 skipped (My Mac, derived data DerivedData/mus-a).
No UI test run or added for the new buttons (UI tests not run by workers). Suggested UI test later: needs a record without audio; the UI test seed has none, so left unwritten.

## 2026-12-02 mus-a: DG-47 background recording and engine restart

Background audio: NOT added. UIBackgroundModes `audio` was checked in Apple documentation (JSON endpoints, fetched 2026-12-02):
- configuring-background-execution-modes (xcode): "Audio, AirPlay, and Picture in Picture" (audio): "The app plays audible content in the background." No mention of recording.
- configuring-your-app-for-media-playback (avfoundation): audio mode described only as playback ("With this mode enabled and your audio session configured, your app is ready to play background audio"); default audio session is "Support for audio playback but not audio recording".
- UIBackgroundModes page lists `audio` with no description.
So the documentation does not verify that the mode keeps microphone capture running, and a recording-only use of a playback mode is the kind of thing App Review questions. Info.plist untouched, "Stay on this screen" copy and the leftApp warning unchanged. Remains: test on a real phone with the mode set (Sahil), and a review-notes justification.
Engine restart (AVAudioEngineConfigurationChange). Apple doc (avfaudio): "When the audio engine's I/O unit observes a change to the audio input or output hardware's channel count or sample rate, the audio engine stops, uninitializes itself, and issues this notification. The nodes remain in an attached and connected state with the previously set formats. The app must reestablish connections if the connection formats need to change." Also: do not deallocate the engine in the handler.
Change: `MicCapture` now drives a `CaptureEngine` seam (`MicEngine` wraps AVAudioEngine; tests use a fake). On the notification it removes the tap, reads the new input format and, if `RecordingBox.accepts` it (same sample rate and channel count as the open file, since AVAudioFile refuses others), reinstalls the tap and starts the engine again, writing to the same file (`restarts` counts it). Otherwise, or if the engine will not start, it stops the engine and sets `interrupted`, so the sheet says the recording stopped and the dancer saves what exists. Copy: the interrupted line now ends "or the microphone changed" (substring "took the microphone" kept for MusicRecordingModelTests).
Tests added (App/UnitTests/MusicEngineRestartTests.swift, 4 on the notification path plus the box check): same format restarts and the file holds 3 s from 2 s before and 1 s after; a 16 kHz input after 44.1 kHz stops and keeps 2 s; a start failure marks stopped; another engine's notification is ignored (invariant: the notification's object is our engine, so a foreign one must not touch the recording); `accepts` against real written data.
Falsified: (1) restart handler replaced by `interrupted = true; return`: aRouteChangeRestarts... and aRouteChangeToAnotherSampleRate... failed. (2) `accepts` check dropped from the guard: aRouteChangeToAnotherSampleRate... failed. Both restored and passing.
Unverified on hardware: whether the real engine honours a reinstalled tap after a real route change, and that real route changes keep the same sample rate. Needs a real phone with headphones plugged in mid-recording.
Counts: MusicCaptureThreadTests and MusicEngineRestartTests green together (exit 0, run with -quiet so per-test counts were not printed; failures listed by name when falsified).
UI tests: none changed. The interrupted copy is not asserted by MusicUITests.
