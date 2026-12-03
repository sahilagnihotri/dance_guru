
---- 2026-12-03 verify-app ----

Scope: does the app hold together with .ballroomTango (commits 2b2b1d7 to 6d5a32c). Read only, no code edited.

Executed
- xcodebuild test -only-testing:DanceGuruTests (DerivedData/verify-app): 225 tests in 37 suites passed, 0 skipped, exit 0, on HEAD c48c2f0 (only notes changed since 6d5a32c).
- Four earlier attempts exited 65 with "Could not launch DanceGuruTests": the bundle id se.agnihotri.danceguru was in use by another running app. Each named a different victim test (FigureRenderTests, ScreenHostTests, MusicEngineRestartTests). The scheme is not parallelizable, so this is sibling agents launching the same app at the same time, not a code fault. FigureRenderTests alone: 8 passed.
- DancePickerTests and PracticeTimelineTests alone: 15 tests in 2 suites passed.
- xcodebuild build-for-testing: exit 0, DanceGuruUITests-Runner.app produced, so the UI tests compile. UI tests not run.
- I did not falsify the implementer's tests myself (read only brief). Their falsification claims are unverified by me.

Switches over Style and RhythmPattern: every one has a .ballroomTango case. No default branches hide it.
- Style.dance, displayName, meter (4/4, 2 beats a count), tempoRangeBPM 124...132.
- RhythmPattern.beatsPerBar 4, tempoPrior 124...132 typical 128 (soft log prior in BeatTracker, so off range songs still track).
- RhythmSynth: staccato hits. BeatTracker.accentTemplate [1, 0.55, 0.8, 0.55].
- PracticeTimeline.pattern maps to .ballroomTango, used by RhythmPlayer, MicListener, MusicLibrary analysis and BeatTapModel.
- LearnSession.defaultTempo 128. CountBarLayout.slowBeats uses meter (2 beats), right for S = 2 quicks.
- StepListView and SequenceGenerator filter by style, so Learn and Practice only show ballroom figures.
- Song tags (SongDetailView, SongRecordView) and Library rows now use DanceChoice.name: "Ballroom tango".
- DancePicker: Ballroom section, ids style.<rawValue>, unique. EndToEndUITests picks by id.

Findings
- Medium: on a compact width (every iPhone) the picker label is DanceChoice.title(compact: true) = style.displayName, so Argentine tango and ballroom tango both read "Tango" in the nav bar. The accessibility value is the full title, so tests pass, but a sighted user cannot tell which dance is chosen. Fix: compact title uses DanceChoice.name ("Ballroom tango").
- Low: SongRecordView style picker is .segmented with four items, one now "Ballroom tango". Likely truncated at phone width. Not checked on device.
- Low: AnnotateView (hidden tool) labels patterns with rawValue.capitalized, giving "Ballroomtango".
- Low: Practice built in tempo stepper is 60...200 for every style; Style.tempoRangeBPM is used only by a test, nowhere in the app.
- Low, pre-existing: song import (MusicLibraryView) defaults to .tango; Practice song list is not filtered by style.
- Ballroom JSON strings and app string literals: no dash punctuation found.
