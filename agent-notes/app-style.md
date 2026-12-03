## app-style 2026-12-03

Items DG-89, DG-90, DG-91. Owned: App/Sources/Practice/, App/Sources/Music/ (not AudioCapture.swift),
App/Sources/Annotate/AnnotateView.swift, their App/UnitTests files.

### DG-89 style labels
- SongRecordView: the segmented Picker over Style.allCases is gone. New `SongStyleMenu` (in
  SongRecordView.swift) is a Menu grouped by dance from `DanceChoice.sections()`, items carry
  `DanceChoice.itemID` ids, the label reads "Style: Ballroom tango" via `DanceChoice.name`. It keeps the
  accessibility id `music.recordStyle`; no UI test referenced that id (grep of App/UITests), so no UI test changed.
- AnnotateView: rhythm picker used `rawValue.capitalized`, giving "Ballroomtango". Now
  `AnnotateView.patternName` maps RhythmPattern to Style with an exhaustive switch and uses `DanceChoice.name`.
- SongDetailView's style picker already used `DanceChoice.name` (flat list, menu style in a Form), left as is.

### DG-90 tempo range
- New `PracticeTempo` enum in PracticeModel.swift: `bounds` 60...200 (unchanged stepper bounds),
  `initial(style)` is LearnSession.defaultTempo moved into `Style.tempoRangeBPM` when there is one,
  `hint(style, bpm)` gives "Competition tempo, 124 to 132 BPM", or "Slower than" / "Faster than" outside it,
  nil for styles without a range. Decision: the default goes inside the range, the stepper still allows
  slower practice, the hint (id `practice.tempoHint`) shows under the stepper on the built-in rhythm.
- Ballroom default was already 128, inside the range, so `initial(typical:range:)` is the testable seam.

### DG-91 song style default and filter
- `MusicLibrary.newSongStyle(settings)`: the first UserSettings' style, tango when none. MusicLibraryView now
  queries UserSettings and passes it to both import and the record sheet (`SongRecordView(model:style:)`).
- Practice song sheet: `PracticeView.songs(_:style:showAll:)` keeps the chosen style's songs in order; a toggle
  "Show songs of every style" (id `practice.allSongs`) shows all, with each row then naming its style. An empty
  filtered list shows a footer (id `practice.noStyleSongs`). The "Dance to a saved song" button still appears
  whenever any playable song exists. The UI test MusicUITests.testPractiseToARecordedSong records a tango song
  with tango chosen, so its row stays visible; build-verified only, UI tests not run.

### Tests (all in App/UnitTests, each falsified)
- AnnotationMarksTests.rhythmPickerUsesStyleNames: broke patternName to rawValue.capitalized, FAILED; restored, PASSED.
- MusicLibraryTests.recordStyleMenuLabelsAreDistinct: broke label to style.displayName, FAILED; restored, PASSED.
- PracticeTimelineTests.builtInTempoStartsInsideTheStylesRange: removed the range clamp, FAILED; restored, PASSED.
- PracticeTimelineTests.tempoHintNamesTheCompetitionRange: hint returned nil, FAILED; restored, PASSED.
- MusicLibraryTests.newSongsTakeTheChosenStyle: always .tango, FAILED; restored, PASSED.
- MusicLibraryTests.practiceSongListFollowsTheChosenStyle: no filter, FAILED; restored, PASSED.
- Targeted run (3 suites): 37 passed. Full app unit suite (DanceGuruTests, device 00006050-001A61DA1151401C,
  with the slot): 231 tests in 37 suites passed, no failures, no skips reported by the summary. That run
  included siblings' uncommitted DanceGuruKit edits in the tree.
- No package sources changed (DanceGuruStore and Kit Music untouched), so no package suite was needed.
- Commits were split per item by file; the intermediate commits (item 1, item 2) were not built on their own,
  only the final combined tree was. The splits are additive (new types, a new init parameter in item 3).

### Deferrals
- No UI test covers the record style menu, the tempo hint or the Practice song filter toggle. Proposed TODO:
  "UI test: pick Ballroom tango in the record sheet menu, see the tempo hint on Practice, and toggle all songs in the song sheet (DG-89 to DG-91)."
- Imported or recorded songs default to the chosen style, but a song recorded before this change keeps tango.
  Proposed TODO: "Offer to retag existing tango songs when the dancer first picks ballroom tango, or accept as is."
