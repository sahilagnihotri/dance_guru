# Music library (DG-37)

> **Status:** DONE (the device hand check is DG-53)

Sahil asked for a way to "record some songs or part of it so user can build up library maybe or maybe be able to pick from shazam or use it", then said yes to both, and that the song "can be with spotify as well".

So the feature is: the dancer plays a song from any source in the room (Spotify on the phone, a Bluetooth speaker, a milonga DJ), Dance Guru records all of it or part of it through the microphone, keeps it in a private music library on the phone, marks its beats and bars with the existing beat tracker, and names it with ShazamKit (title, artist, artwork, Apple Music link when Shazam has one). The dancer then practises to a saved song: the figures move on the song's own counts, exactly, because the beats were found once over the whole recording and playback runs on the player's sample clock. Importing an audio file from Files is a cheap second source that reuses everything after the recording step.

This document is the design. No app code is written until it is committed.

## 1. Facts this design rests on

Each fact says where it was checked. "Unverified" means it was not checked and the design does not depend on it being true.

### ShazamKit

| Fact | Source |
|---|---|
| ShazamKit names a song from a short piece of audio. It works from a one way acoustic signature: "it's not possible to convert the signature back to the recording". Matches work on noisy, partial audio "such as with a partial recording of background music playing in a restaurant". | ShazamKit overview, developer.apple.com/documentation/shazamkit |
| ShazamKit gives metadata only, never the song's audio. `SHMediaItem` carries title, artist, `artworkURL`, `appleMusicURL` (iOS 15), `shazamID`, and more. | SHMediaItem, SHMediaItem.appleMusicURL, artworkURL pages |
| `SHSession` (iOS 15) matches a signature: `await session.result(from: signature)` returns `.match`, `.noMatch(signature)` or `.error(error, signature)`. | SHSession page, its sample code |
| `SHSignatureGenerator` turns audio into a signature: `append(_ buffer: AVAudioPCMBuffer, at: AVAudioTime?)` takes PCM at 48000, 44100, 32000 or 16000 Hz (iOS 15); `class func signature(from asset: AVAsset) async throws -> SHSignature` makes one from any asset with audio tracks (iOS 16). | SHSignatureGenerator append(_:at:) and generateSignature(from:completionHandler:) pages |
| A signature can be "too long or too short to make a match" (`SHError.Code.signatureDurationInvalid`). The documented limits in seconds were not found. | SHError.Code page. Limits: unverified |
| Other error codes to handle: `matchAttemptFailed` (a Shazam server issue), `invalidAudioFormat`, `signatureInvalid`, `audioDiscontinuity`, `mediaLibrarySyncFailed`. | SHError.Code page |
| `SHManagedSession` (iOS 17) records from the microphone itself and matches; it "won't accept audio or signatures that it didn't generate". WWDC23 10051: "Microphone permission is required to use Managed Session" and "Matching arbitrary signatures with managedSession is not supported." | SHManagedSession page; WWDC23 session 10051 transcript |
| `SHLibrary` (iOS 17) is the user's synced Shazam library, `SHLibrary.default`, with `items`, `addItems(_:)`, `removeItems(_:)`. **An app cannot read the user's Shazam history.** WWDC23 10051: "your app can only read and delete what it has added to the library. Items returned when you read are specific to your app and do not represent the entire library." The `removeItems` page: "Apps can only remove media items that it added to the library with addItems(_:)." Added items show in the Shazam app and Control Center music recognition and sync across devices. | SHLibrary pages; WWDC23 10051 |
| `addItems` only accepts items with a numeric `shazamID`. | SHLibrary.addItems(_:) page |
| `SHMediaLibrary` is deprecated as of iOS 18. Not used. | SHMediaLibrary page (deprecatedAt 18.0) |
| Matching against the Shazam catalog needs the **ShazamKit App Service** on the App ID: Certificates, Identifiers and Profiles, Identifiers, the App ID, App Services tab, tick ShazamKit. A custom catalog does not need it. | developer.apple.com/help/account/configure-app-services/shazamkit; SHSession page ("If you are using a custom catalog, you don't need to enable ShazamKit") |
| Whether the app also needs an entitlement key in `DanceGuru.entitlements`. The help page lists only the App ID checkbox. | Unverified. The plan adds no key; if a device match fails with a signing or authorisation error, this is the first thing to recheck |
| What ShazamKit does in the iOS Simulator and in "Designed for iPhone" on My Mac. | Unverified. The design does not need it: every test uses a fake matcher, and the real matcher is checked by hand on the iPhone |

So "pick from Shazam" in the sense of browsing what the dancer already Shazamed in the Shazam app is **not possible**. What is possible, and what this plan builds: Dance Guru does its own Shazam match on the recording, and can optionally add that match to the user's Shazam library (`SHLibrary.addItems`) so it shows in the Shazam app.

### Where the audio comes from

| Fact | Source |
|---|---|
| Spotify cannot hand its audio to another app. Its iOS SDK (App Remote) controls playback inside the Spotify app, and "all the heavy lifting of playback is offloaded to the Spotify app itself"; the old streaming SDK was discontinued. No public iOS API lets one app read another app's audio output. | github.com/spotify/ios-sdk README; Spotify developer forum threads on the retired streaming SDK. The "no public API" part is general iOS knowledge, not a single page |
| So the only route for a Spotify song is acoustic: Spotify plays through a speaker, the microphone hears it. That is exactly what the existing Practice "Listen to music" does already. If the dancer has headphones in, the microphone hears nothing useful, and the UI must say "play it out loud". | Follows from the row above |
| The existing mic setup, `.playAndRecord`, mode `.measurement`, options `.mixWithOthers, .defaultToSpeaker, .allowBluetoothA2DP`, lets Spotify on the same phone keep playing while the mic records. | `App/Sources/Audio/MicListener.swift` comment; on device confirmation is part of DG-19, not rechecked here |
| `NSMicrophoneUsageDescription` is already in `App/Info.plist`. Its text says "Nothing is recorded unless you choose to record a practice", which becomes untrue for songs and must change. | `App/Info.plist` |
| An Apple Music song named by Shazam cannot be beat tracked from MusicKit: MusicKit plays through the system player and gives the app no samples. Playing it needs a subscription. | Unverified as a documented statement; not built here, see deferred D3 |

### Privacy and the legal point

Recordings and imported files stay on the device in the app's own folder. The design never uploads them, never syncs the audio to iCloud (only the small `SavedSong` record syncs, the same rule as practice videos), and offers **no share or export button** for songs, unlike videos. Only the Shazam signature leaves the phone, and Apple documents that a signature cannot be turned back into audio. Whether keeping a private recording of a commercial song is allowed depends on the country's private copying rules; this is not legal advice and was not checked. The design's position is: private, on device, for the user's own practice, never redistributed by the app. One honest gap: files in Documents are included in the user's own encrypted iCloud or computer backup; that is the user's private backup, not distribution, and the plan keeps songs there so a restored phone keeps its library.

### The beat tracker on a whole song

`BeatTracker` (Packages/DanceGuruAudio) is streaming, but it already keeps every beat older than 4 s as "frozen" (`frozen`, `frozenIdx`), so after feeding a whole recording its `estimate.beatTimes` covers the whole song, and `downbeatTimes` marks bar starts with the style's accent template. Offline analysis is therefore "feed the file in 4096 sample chunks, read the final estimate". The audio worker's notes measured F 0.98 to 0.99 on synth rhythms; real tango is DG-3's open question, so the song screen shows the tempo and lets the dancer tap to correct, as Practice does.

## 2. How the music library relates to the video library

They stay separate types with a shared shape:

- Videos are practice recordings of the screen (`SavedSession`, `RecordingFiles` in `Documents/Recordings`, `SessionLibrary`). Songs are audio the dancer dances to (`SavedSong`, `SongFiles` in `Documents/Music`, `MusicLibrary`).
- Both keep the media file on the device and sync only the record. Both show "On another device" when the record arrived by sync without its file.
- The Library tab holds both, with a segmented picker at the top: **Videos** and **Songs**. This keeps four tabs and puts "my stuff" in one place. The tab icon changes from `film.stack` to `books.vertical` and the title stays "Library".
- `SongFiles` copies the small `RecordingFiles` helper rather than generalising it: the video code is tested and in use, and a shared generic type is a refactor with no user benefit now.

## 3. File layout

New and changed files, all inside the owned paths.

```
Packages/DanceGuruAudio/Sources/DanceGuruAudio/
  BeatGrid.swift            new: Codable beat grid + beat(atSeconds:) mapping
  SongAnalysis.swift        new: whole song offline analysis on BeatTracker
Packages/DanceGuruAudio/Tests/DanceGuruAudioTests/
  BeatGridTests.swift       new
  SongAnalysisTests.swift   new
Packages/DanceGuruStore/Sources/DanceGuruStore/
  SavedSong.swift           new: SwiftData model
  UserProgress.swift        changed: DanceGuruSchema.models gains SavedSong
Packages/DanceGuruStore/Tests/DanceGuruStoreTests/
  SavedSongTests.swift      new
App/Sources/Music/          new folder
  SongFiles.swift           Documents/Music folder: names, adopt, sidecar JSON, remove
  MusicLibrary.swift        save, analyse, rename, delete a song with its files
  AudioCapture.swift        protocol AudioCapture, MicCapture (real), SynthCapture (UI tests)
  SongMatcher.swift         protocol SongMatcher, SongMatch, ShazamMatcher (real), FakeMatcher
  AudioFileReader.swift     reads any audio file to mono Float samples, off the main actor
  SongRecordingModel.swift  @Observable state machine for record, stop, analyse, identify
  SongImport.swift          Files import: copy, convert to m4a, analyse, identify
  SongPlayer.swift          plays a saved song, reports seconds from the sample clock
  MusicLibraryView.swift    the Songs list, record and import buttons
  SongRecordView.swift      the recording sheet with level meter and timer
  SongDetailView.swift      artwork, title, artist, tempo, rename, identify, practise, delete
  MusicFactory.swift        real or fake capture and matcher, chosen by LaunchOptions.isUITesting
App/Sources/Library/LibraryView.swift      changed: Videos | Songs picker
App/Sources/Practice/PracticeTimeline.swift changed: PracticeSource.song, PracticePhase.song, songBeat
App/Sources/Practice/PracticeModel.swift   changed: useSong(_:)
App/Sources/Practice/PracticeView.swift    changed: "Dance to a saved song" option and picker
App/Sources/RootView.swift                 changed: Library tab icon
App/Info.plist                             changed: microphone usage text
App/UnitTests/
  MusicBeatGridAppTests.swift, MusicLibraryTests.swift, MusicCaptureThreadTests.swift,
  MusicMatcherTests.swift, MusicRecordingModelTests.swift, MusicImportTests.swift,
  MusicPlayerTests.swift, PracticeTimelineTests.swift (changed)
App/UITests/
  MusicUITests.swift        new
```

`project.yml` needs no change: ShazamKit and AVFAudio are system frameworks linked by `import`, and the app folders are synced folders. `App/DanceGuru.entitlements` gets no change (see the unverified entitlement row above).

## 4. Types and signatures

### DanceGuruAudio

```swift
/// Beats of one recorded song, found once over the whole recording. Times in seconds from the file's start.
public struct BeatGrid: Codable, Equatable, Sendable {
    public static let formatVersion = 1
    public var version: Int            // formatVersion; a newer one is re-analysed, never misread
    public var bpm: Double
    public var beatTimes: [Double]     // sorted
    public var downbeatTimes: [Double] // subset of beatTimes
    public var confidence: Double      // the tracker's final confidence, 0...1
    public var durationSeconds: Double

    /// Beat number at a time in the song, 0 at the first downbeat, so the figures start on a bar line.
    /// Linear between tracked beats; before the first beat and after the last it extends at `bpm`.
    /// Negative before the first downbeat (the figures wait in their starting pose). Nil for an empty grid.
    public func beat(atSeconds t: Double) -> Double?
    public var firstDownbeat: Double? { get }
    public var isUsable: Bool { get }   // at least 8 beats and confidence >= 0.3
}

public enum SongAnalysis {
    /// Feeds the samples to a fresh BeatTracker in 4096 sample chunks and returns its final estimate as a grid.
    /// Silence or noise gives an empty, unusable grid, never a made up tempo.
    public static func beatGrid(samples: [Float], sampleRate: Double, pattern: RhythmPattern) -> BeatGrid
}
```

Data format of the sidecar file `<song file name>.beats.json`: the JSON encoding of `BeatGrid`, keys as the property names, for example `{"version":1,"bpm":118.2,"beatTimes":[0.51,1.02,...],"downbeatTimes":[0.51,2.54,...],"confidence":0.82,"durationSeconds":184.3}`. It is derived data: if it is missing, unreadable or of a newer version, the app analyses the audio again.

### DanceGuruStore

```swift
/// A song in the music library. The audio stays on this device; only this record syncs.
/// CloudKit rules as for every model here: defaults on every attribute, nothing unique, enums as raw strings.
@Model public final class SavedSong {
    public var id: UUID = UUID()
    public var createdAt: Date = Date.distantPast
    public var title: String = ""          // Shazam's title, the user's own, or "Song, 2 Dec 18:40"
    public var artist: String = ""
    public var artworkURLString: String = ""
    public var appleMusicURLString: String = ""
    public var shazamID: String = ""
    var styleRaw: String = Style.tango.rawValue
    var originRaw: String = "recorded"     // "recorded" or "imported"
    public var audioFileName: String = ""  // inside Documents/Music
    public var durationSeconds: Double = 0
    public var bpm: Double = 0             // copied from the grid for the list row
    public init(createdAt: Date = .now)
    public var style: Style { get set }
    public var origin: SongOrigin { get set }   // public enum SongOrigin: String { case recorded, imported }
    public var isNamed: Bool { get }            // !shazamID.isEmpty || title was typed by the user
}
```

Adding a model to the CloudKit schema: the development environment picks it up on first sync; before a TestFlight or App Store build the schema must be deployed to production in the CloudKit Console. That is Sahil's action (standard CloudKit practice, not rechecked today).

### App, capture and matching (the two injection points)

```swift
/// Records the room into an audio file. Real: the microphone. Tests: a synthesised rhythm.
@MainActor protocol AudioCapture: AnyObject {
    var permission: MicPermission { get }               // reuse MicListener.Permission shape
    func requestPermission() async -> Bool
    func start(to url: URL) throws                      // writes AAC .m4a
    func stop() async throws -> Double                  // finished, closed file; returns seconds written
    var level: Float { get }                            // 0...1 for the meter, read on the main actor
}

/// Names a recorded song. Real: ShazamKit. Tests: fixed answers.
protocol SongMatcher: Sendable {
    func identify(fileAt url: URL) async throws -> SongMatch?   // nil means Shazam found nothing
}

struct SongMatch: Equatable, Sendable {
    var title: String
    var artist: String
    var artworkURL: URL?
    var appleMusicURL: URL?
    var shazamID: String?
    init(_ item: SHMediaItem)   // the mapping is unit tested with SHMediaItem(properties:)
}
```

`MicCapture` is a second AVAudioEngine user beside `MicListener`, with the same audio session setup. Its tap is installed by a `nonisolated static func installTap(on:format:file:levels:)`, the same pattern as `MicListener.installTap`: the closure runs on the audio thread, writes the buffer to an `AVAudioFile` held in a lock protected box (`@unchecked Sendable`, like `TrackerBox`), updates the level, and never touches the main actor. Writing to the file on the tap thread is what Apple's recording samples do; the box closes the file in `stop()` after `removeTap`. AAC settings: 44.1 kHz, mono, 96 kbit/s (about 0.7 MB a minute). Recording stops on its own at 8 minutes.

`ShazamMatcher.identify` reads a 12 second window starting at 20 percent into the file (skipping a quiet intro) through `AudioFileReader`, converts it to 44.1 kHz mono PCM, appends it to an `SHSignatureGenerator`, and calls `SHSession().result(from:)`. On `.noMatch` or `signatureDurationInvalid` it tries two more windows (start, and 60 percent). Window length is a choice, not a documented limit; it becomes a measured note after the device check. It runs off the main actor; nothing from ShazamKit is handed a main actor closure.

`SynthCapture` (UI tests and My Mac) writes `RhythmSynth.render(pattern: .tango, bpm: 120, ...)` for as long as the recording ran, so the rest of the pipeline (analysis, library, practice) runs on real audio with known beats. `FakeMatcher` returns `SongMatch(title: "Test Tango", artist: "Test Orchestra", ...)`, or nil, or throws, as each test sets it. `MusicFactory.make(uiTesting:)` picks fakes when `LaunchOptions.current.isUITesting`, the same switch `Recorders.make(uiTesting:)` uses, so `DanceGuruApp.swift` (not owned) needs no change.

### App, state and library

```swift
@MainActor @Observable final class SongRecordingModel {
    enum State: Equatable {
        case idle, micDenied
        case recording(since: Date)
        case analysing          // reading the file and finding beats
        case naming             // asking Shazam
        case done(UUID)         // the saved song's id
        case failed(String)
    }
    init(capture: AudioCapture, matcher: SongMatcher, files: SongFiles, now: @escaping () -> Date = Date.init)
    func start() async
    func stop(style: Style, context: ModelContext) async  // save first, then analyse, then name; a failure later keeps the song
    func cancel()                                         // discards the temp file, saves nothing
    static let minimumSeconds = 10.0                      // shorter is discarded with a message
}

enum MusicLibrary {
    @MainActor static func save(_ temp: URL, origin: SongOrigin, style: Style, duration: Double,
                                at: Date, files: SongFiles, context: ModelContext) throws -> SavedSong
    static func analyse(_ song audio: URL, style: Style) async throws -> BeatGrid   // off the main actor
    @MainActor static func apply(_ grid: BeatGrid, to song: SavedSong, files: SongFiles, context: ModelContext) throws
    @MainActor static func apply(_ match: SongMatch, to song: SavedSong, context: ModelContext) throws
    @MainActor static func rename(_ song: SavedSong, title: String, artist: String, context: ModelContext) throws
    @MainActor static func setStyle(_ style: Style, of song: SavedSong, files: SongFiles, context: ModelContext) async throws // re-analyses
    @MainActor static func delete(_ song: SavedSong, files: SongFiles, context: ModelContext) throws  // audio, sidecar, record
}
```

Order matters in `stop`: the audio is saved and recorded first, so a crash or a Shazam failure never loses a recording; analysis and naming update the saved record.

`SongImport`: the Songs list's import button opens `.fileImporter(allowedContentTypes: [.audio])`. The picked URL is security scoped (`startAccessingSecurityScopedResource`), copied, converted to AAC m4a with `AVAudioFile` read and write (so every song in the library has one format), then saved with origin `imported` and analysed and named like a recording. A file the system cannot decode (for example a DRM protected purchase; unverified which files fail) shows "This file cannot be read", and nothing is saved.

### App, practice

```swift
enum PracticeSource: Equatable { case mic, builtIn, song(UUID) }
enum PracticePhase: Equatable { ..., case song(title: String) }   // status "Dancing to <title>"

extension PracticeTimeline {
    /// The music beat for a saved song after `seconds` of playback: the grid's beat, nil for an unusable grid.
    static func songBeat(seconds: Double, grid: BeatGrid) -> Double?
}

@MainActor final class SongPlayer {   // AVAudioEngine + AVAudioPlayerNode.scheduleFile, like RhythmPlayer
    func start(file: URL) throws
    func stop()
    var seconds: Double? { get }       // from the player's sample clock
}

extension PracticeModel { func useSong(_ song: SavedSong, grid: BeatGrid, file: URL) }
```

`PracticeModel.musicBeat` gains `case .song: player.seconds.flatMap { PracticeTimeline.songBeat(seconds: $0, grid: grid) }`. Tap to correct for songs is deferred (D5): with a whole song analysed, a wrong grid is fixed by choosing the style again, which re-analyses with that style's tempo prior.

## 5. UI placement and accessibility identifiers

Library tab (icon `books.vertical`):

| Element | Identifier |
|---|---|
| Videos or Songs picker | `library.kind` (segments "Videos", "Songs") |
| Songs list row | `music.row` |
| Empty state | `music.empty` ("No songs yet. Play a song out loud and record it, or import a file.") |
| Record a song button | `music.record` |
| Import a file button | `music.import` |
| Recording sheet: timer | `music.timer` |
| Recording sheet: level meter | `music.level` |
| Recording sheet: hint | `music.hint` ("Play the song out loud near the phone. Headphones will not work.") |
| Recording sheet: stop and save | `music.stop` |
| Recording sheet: cancel | `music.cancel` |
| Progress while analysing or naming | `music.progress` (label "Finding the beat" or "Naming the song") |
| Microphone refused message | `music.micDenied`, with `music.openSettings` |
| Detail: artwork | `music.artwork` (music.note image when there is none) |
| Detail: title and artist | `music.title`, `music.artist` |
| Detail: tempo and confidence | `music.tempo` ("118 BPM", or "Beat not found" for an unusable grid) |
| Detail: style picker | `music.style` |
| Detail: rename | `music.rename` (sheet with `music.renameTitle`, `music.renameArtist`, `music.renameSave`) |
| Detail: name with Shazam again | `music.identify` |
| Detail: add to my Shazam library | `music.addToShazam` (shown only for a match with a shazamID) |
| Detail: open in Apple Music | `music.appleMusic` (shown only when Shazam gave a link) |
| Detail: practise to this song | `music.practise` (disabled with `music.tempo` explaining when the grid is unusable) |
| Detail: delete | `music.delete` |
| Error text | `music.error` |

Practice tab: the chooser gains a third button "Dance to a saved song" (`practice.useSong`), shown only when at least one song has a usable grid and its audio is on this device. It opens a sheet listing those songs (`practice.songRow`). While a song plays the existing running view is used (`practice.pulse`, `practice.tempo`, `practice.count`, `practice.stop`) and `practice.status` reads "Dancing to <title>". `music.practise` on the detail screen switches to the Practice tab and starts the song; the tab switch uses a `@State` selection on `MainTabs` in `RootView.swift`.

## 6. Tests that prove each part

Every test is falsified before it counts: the mutation named in the row is applied, the test must fail, then the code is restored and it must pass. Results go in `agent-notes/music.md`.

| Part | Test | Falsify by |
|---|---|---|
| BeatGrid mapping | `beat(atSeconds:)` is 0 at the first downbeat, 1 at the next beat, 0.5 halfway, negative before, extends at bpm past the last beat; empty grid gives nil | drop the downbeat offset; return the raw beat index |
| BeatGrid format | JSON round trip; a grid with `version` 2 is reported as needing analysis | skip the version check |
| SongAnalysis | 60 s synth tango at 120 BPM: bpm within 1 percent, F measure at least 0.9 against the synth's beats, first beat before 1 s and last after 58 s (the whole song, not only the last window); milonga 90 and vals 160 cases; 20 s of silence gives an unusable grid | analyse only the last 20 s; force confidence 1 |
| SongAnalysis speed | a 4 minute song analyses in under 10 s in a release build on My Mac (measured, reported) | none, it is a measurement |
| SavedSong | defaults, unknown style raw falls back to tango, schema includes SavedSong, insert and fetch in memory | remove it from `models` |
| SongFiles and MusicLibrary | save moves the file into the folder and inserts a record; delete removes audio, sidecar and record; a missing file is not an error; grid sidecar written and read back | skip the sidecar removal; skip the move |
| MicCapture on the audio thread | `MicCapture.installTap` on an offline engine rendered from a background queue writes a playable file of the right length and never runs on the main actor (pattern of `AudioThreadTests`) | write the tap inside a main actor method (expect the Swift 6 trap to fail the run) |
| SongMatch mapping | `SongMatch(SHMediaItem(properties: [.title: ..., .artist: ..., .shazamID: "123"]))` maps every field; missing artwork gives nil | swap title and artist |
| SongRecordingModel | with SynthCapture and FakeMatcher: idle, recording, analysing, naming, done; record saved before naming; no match keeps the dated title; matcher throws keeps the song and shows no error state; recording under 10 s saves nothing; refused permission gives `micDenied`; cancel saves nothing | save after naming; ignore minimumSeconds |
| SongImport | importing a generated 30 s WAV makes an m4a in the folder with a usable grid; a text file renamed .mp3 fails with nothing saved | skip conversion |
| Practice timeline | `songBeat` on a known grid; `PracticePhase.song` status text; sequence beat for a song wraps like the built in rhythm | use builtInBeat for songs |
| SongPlayer | plays a short synth file in an offline engine and reports seconds advancing (or, if the player clock cannot run offline, the seconds mapping is tested as a pure function) | return 0 |
| UI: record and practise | `MusicUITests`: Library, Songs, Record, wait 12 s, Stop; a row named "Test Tango" appears; open it, `music.tempo` reads "120 BPM"; Practise; Practice shows "Dancing to Test Tango" and `practice.count` moves on; back in Library, delete; the row is gone | FakeMatcher returns nil (title check fails); SongPlayer never starts (count stuck) |
| UI: refused mic | Songs, Record, deny the permission alert, `music.micDenied` shows | skip the permission check |
| Hand check on the iPhone (Sahil) | record a Spotify song played from the phone's own speaker and one from a separate speaker; both named by Shazam; practise to each and judge the counts by ear | cannot run in the simulator |

The import picker itself is not driven by a UI test (the system document picker is outside the app); the import code below it is unit tested. That gap is deferred as D6.

## 7. Order of commits

Each is one component; each builds and its tests pass, falsified as above.

1. This plan, and `agent-notes/music.md`.
2. DanceGuruAudio: `BeatGrid` and `SongAnalysis` with `BeatGridTests`, `SongAnalysisTests` and the speed measurement.
3. DanceGuruStore: `SavedSong`, schema change, `SavedSongTests`.
4. App: `SongFiles`, `MusicLibrary` save, analyse, apply, rename, delete, with `MusicLibraryTests`.
5. App: `AudioCapture`, `MicCapture`, `SynthCapture`, `MusicCaptureThreadTests`.
6. App: `SongMatcher`, `SongMatch`, `ShazamMatcher`, `FakeMatcher`, `MusicMatcherTests`.
7. App: `SongRecordingModel` and `MusicFactory`, `MusicRecordingModelTests`.
8. App: `AudioFileReader` and `SongImport`, `MusicImportTests`.
9. App: Library Videos or Songs picker, `MusicLibraryView`, `SongRecordView`, `SongDetailView`, Info.plist microphone text, `MusicUITests` record part.
10. App: `SongPlayer`, practice source `.song`, chooser button and picker, tab switch from the detail screen, `PracticeTimelineTests` and the `MusicUITests` practise part.
11. App: "Add to my Shazam library" (`SHLibrary.default.addItems`) behind the protocol, with a fake test.
12. Plan status to DONE once the hand check is recorded (by the main session).

## 8. Sahil's actions

- Tick **ShazamKit** under App Services for the App ID `se.agnihotri.danceguru` (team 5W67TF3579) in Certificates, Identifiers and Profiles. Without it Shazam matching fails on device; everything else works and songs keep a dated title.
- Before a TestFlight build: deploy the CloudKit schema (now with `SavedSong`) to production in the CloudKit Console.
- On the iPhone: the hand check in section 6.

## 9. Deferred (need TODO IDs from the main session)

- D1: Live naming while recording (an `SHSession.matchStreamingBuffer` on the same tap) so the title appears before Stop. Matching the saved file afterwards is simpler and serves imports too.
- D2: Trim a recording (keep only part of what was recorded) on the detail screen. The first version records "part of a song" by when the dancer presses Record and Stop.
- D3: Play a Shazam named song from Apple Music with MusicKit (needs a subscription; the app gets no samples, so it would fall back to live mic tracking).
- D4: Whether ShazamKit matches in the Simulator and in Designed for iPhone on My Mac: unverified, and no test depends on it.
- D5: Tap to correct the beat grid of a saved song.
- D6: The Files import picker has no UI test; only the code beneath it is tested.
- D7: The signature window (12 s at 20 percent) and the documented signature length limits are unverified; measure on device.
- D8: Real tango accuracy of the offline grid depends on DG-3's annotated set.
