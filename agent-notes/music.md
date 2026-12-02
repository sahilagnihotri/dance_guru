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
