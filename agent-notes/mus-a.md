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
