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
